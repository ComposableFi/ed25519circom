pragma circom 2.0.0;

include "./lt.circom";

// Template for Chunked Adder
// m: Number of bits in each input
// n: Number of inputs
template ChunkedAdd(m, n){
  assert(n >= 0 && m >= n);

  // Calculate the total number of outputs based on inputs
  var numOutputs = calculateNumOutputs(m, n, 85);
  var i;
  var j;
  var power =  2 ** 85;

  // Define input signal for a 2D array of size [n][m]
  signal input in[n][m];
  // Define partial sum signals for each column (m bits each)
  signal psum[m];
  // Define carry signals for each output
  signal carry[numOutputs];
  // Define output signals (numOutputs bits)
  signal output out[numOutputs];

  // Create an array of LessThanPower components for each input bit
  component lt1[n][m];

  for(i = 0; i < n; i++) {
    for (j = 0; j < m; j++) {
      // Connect each input bit to a LessThanPower component
      lt1[i][j] = LessThanPower(85);
      lt1[i][j].in <== in[i][j];
      // Ensure the output of each LessThanPower component is 1
      lt1[i][j].out === 1;
    }
  }

  var acc;
  // Calculate the partial sums for each column (m bits)
  for (j = 0; j < m; j++){
    acc = 0;

    for (i = 0; i < n; i++) {
      // Accumulate the input bits column-wise
      acc += in[i][j];
    }

    // Store the partial sum in the psum array
    psum[j] <== acc;
  }

  // Initialize the first carry as 0

  carry[0] <== 0;

  signal nextCarries[m];
  signal temp[m];
  signal currentSums[m];

  component currentSumsLt[m];
  component divisionsModulus[m];

  // Perform the addition and carry propagation
  // reference:
  // https://docs.circom.io/circom-language/basic-operators/#examples-using-operators-from-the-circom-library

  for (i = 0; i < m; i++){
    // Calculate the current output by adding the partial sum and carry
    currentSums[i] <== psum[i] + carry[i];
    out[i] <-- currentSums[i] % power; // modulo base, remainder
    temp[i] <-- out[i] \ power; // divide by base, quotient

    // ensure that divisions doesn't overflow modulus
    divisionsModulus[i] = LessThanEd25519Modulus();
    divisionsModulus[i].in <== out[i];
    divisionsModulus[i].out === 1;

    // ensure that the division is correct
    out[i] === temp[i] * power + out[i];

    // Calculate the next carry by dividing the sum by the base (e.g., binary)
    nextCarries[i] <-- currentSums[i] \ power;
    carry[i + 1] <==  nextCarries[i];

    currentSums[i] === carry[i + 1] * power + out[i];
  }

  // Continue carry propagation for the remaining outputs
  for (i = m; i < numOutputs-1; i++) {
    // Calculate the current output by taking modulo base
    out[i] <== carry[i] % power;

    // Calculate the next carry
    carry[i + 1] <== carry[i] \ power;

    // Ensure that the intermediate carry and out values stay within range (base + carry bit)
    currentSumsLt[i] = LessThanPower(86);
    currentSumsLt[i].in <== currentSums[i];
    currentSumsLt[i].out === 1;
  }

  // The last output is the final carry
  out[numOutputs-1] <== carry[numOutputs-1];

  // Create an array of LessThanPower components for each output bit
  component lt2[numOutputs];
  for(i = 0; i < numOutputs; i++) {
    // Connect each output bit to a LessThanPower component
    lt2[i] = LessThanPower(85);
    lt2[i].in <== out[i];
    // Ensure that each output bit times its LessThanPower component's output is the same as the output itself
    out[i] * lt2[i].out === out[i];
  }
}

// Template for Chunked Adder with Irregular Input Sizes
// m: Size of the larger input (a)
// n: Size of the smaller input (b)
// base: Base for calculations (e.g., 2 for binary)
// This function assumes m>=n
template ChunkedAdderIrregular(m, n, base){
    assert(m >= n);
    // Define input signals for two arrays a and b
    signal input a[m];
    signal input b[n];
    // Define partial sum signals (m bits)
    signal psum[m];
    // Define carry signals (m + 1 bits)
    signal carry[m + 1];
    // Define output signals (m + 1 bits)
    signal output sum[m + 1];

    // Calculate the power based on the specified base
    var power = 2 ** base;

    // Calculate the partial sums for the first n bits
    for (var i = 0; i < n ; i++){
        psum[i] <== a[i] + b[i];
    }

    // For the remaining bits in a, just copy the value from a
    for (var i = n; i < m ; i++){
        psum[i] <== a[i];
        // Ensure that each addition result is within range
        assert(psum[i] < power);
    }

    // Initialize the first carry as 0
    carry[0] <== 0;

    component lt3[m + 1];
    component lt4[m + 1];

    // Perform addition and carry propagation
    for (var i = 0; i < m; i++){
        var currentSum = psum[i] + carry[i];

        sum[i] <-- currentSum % power; // modulo base, remainder
        carry[i + 1] <-- currentSum \ power; // divide by base, quotient

        // assert the carry is computed correctly
        psum[i] + carry[i] === carry[i + 1] * power + sum[i];

        // sum[i] is guaranteed to be below 2^base as it is the modulus of power (2^base)
        // check for carry
        lt4[i] = LessThanPower(85);
        lt4[i].in <== carry[i + 1];
        lt4[i].out === 1;
    }

    // The last output is the final carry
    sum[m] <== carry[m];

    // Create LessThanPower components to assert that the first and last outputs are 1
    component lt1 = LessThanPower(85);
    lt1.in <== sum[0];
    lt1.out === 1;

    component lt2 = LessThanPower(85);
    lt2.in <== sum[m];
    lt2.out === 1;
}

// Define a function to calculate the number of outputs based on inputs
function calculateNumOutputs(m, n, base) {
  // Calculate the number of outputs using the following formula:
  // Number of outputs = m (size of larger input) +
  //                     (n \ base) (number of smaller input bits in groups of base bits) +
  //                     1 (additional output)
  return m + (n \ base) + 1;
}
