pragma circom 2.0.0;

include "./lt.circom";

// Template for Chunked Adder
// m: Number of bits in each input
// n: Number of inputs
// base: Base for calculations (e.g., 2 for binary)
template ChunkedAdd(m, n, base){
  assert(n >= 0 && m >= n);
  assert(base >= 0 && base < 256);
  // Calculate the total number of outputs based on inputs
  var numOutputs = calculateNumOutputs(m, n, base);
  var i;
  var j;
  var power =  2 ** base;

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
      lt1[i][j] = LessThanPower(base);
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

  signal divisions[m];
  signal nextCarries[m];
  signal temp[m];

  // Perform the addition and carry propagation
  // reference: 
  // https://docs.circom.io/circom-language/basic-operators/#examples-using-operators-from-the-circom-library
  
  for (i = 0; i < m; i++){
    // Calculate the current output by adding the partial sum and carry
    var currentSum = psum[i] + carry[i];
    divisions[i] <-- currentSum % power; // modulo base, remainder
    temp[i] <-- divisions[i] \ power; // divide by base, quotient
    divisions[i] === temp[i] * power + divisions[i]; // ensure that the division is correct
    
    
    out[i] <== divisions[i];

    // Calculate the next carry by dividing the sum by the base (e.g., binary)
    nextCarries[i] <-- currentSum \ power;
    carry[i + 1] <==  nextCarries[i];
    
    currentSum === carry[i + 1] * power + out[i];
  }

  // Continue carry propagation for the remaining outputs
  for (i = m; i < numOutputs-1; i++) {
    // Calculate the current output by taking modulo base
    out[i] <== carry[i] % power;

    // Calculate the next carry
    carry[i + 1] <== carry[i] \ power;

    // Ensure that the intermediate carry and out values stay within range
    assert((psum[i] + carry[i]) < (power * 2));
  }

  // The last output is the final carry
  out[numOutputs-1] <== carry[numOutputs-1];

  // Create an array of LessThanPower components for each output bit
  component lt2[numOutputs];
  for(i = 0; i < numOutputs; i++) {
    // Connect each output bit to a LessThanPower component
    lt2[i] = LessThanPower(base);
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

    signal remainders[m + 1];
    signal quotients[m + 1];
    signal divideBaseTemp[m + 1];

    component lt3[m + 1];
    component lt4[m + 1];

    // Perform addition and carry propagation
    for (var i = 0; i < m; i++){
        var currentSum = psum[i] + carry[i];

        remainders[i] <-- currentSum % power; // modulo base, remainder
        divideBaseTemp[i] <-- remainders[i] \ power; // divide by base, quotient
        remainders[i] === divideBaseTemp[i] * power + remainders[i]; // ensure that the division is correct

        sum[i] <== remainders[i];

        quotients[i] <-- currentSum \ power;
        carry[i + 1] <== quotients[i];

        currentSum === carry[i + 1] * power + sum[i];

        // Ensure that sum[i] and carry[i + 1] are both below 2^base
        lt3[i] = LessThanPower(base);
        lt3[i].in <== sum[i];
        lt3[i].out === 1;

        lt4[i] = LessThanPower(base);
        lt4[i].in <== carry[i + 1];
        lt4[i].out === 1;
    }

    // The last output is the final carry
    sum[m] <== carry[m];

    // Create LessThanPower components to assert that the first and last outputs are 1
    component lt1 = LessThanPower(base);
    lt1.in <== sum[0];
    lt1.out === 1;

    component lt2 = LessThanPower(base);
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
