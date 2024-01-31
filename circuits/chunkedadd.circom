pragma circom 2.0.0;

include "./lt.circom";

// Template for Chunked Adder
// m: Number of bits in each input
// n: Number of inputs
template ChunkedAdd(m){
  // Calculate the total number of outputs based on inputs
  var numOutputs = calculateNumOutputs(m, 2, 85);
  var i;
  var j;
  var power =  2 ** 85;

  // Define input signal for a 2D array of size [n][m]
  signal input in[2][m];
  // Define partial sum signals for each column (m bits each)
  signal psum[m];
  // Define carry signals for each output
  signal carry[numOutputs];
  // Define output signals (numOutputs bits)
  signal output out[numOutputs];

  // Create an array of LessThanPower components for each input bit
  component lt1[2][m];

  for(i = 0; i < 2; i++) {
    for (j = 0; j < m; j++) {
      // Connect each input bit to a LessThanPower component
      lt1[i][j] = LessThanPower();
      lt1[i][j].in <== in[i][j];
      // Ensure the output of each LessThanPower component is 1
      lt1[i][j].out === 1;
    } 
  }

  var acc;
  // Calculate the partial sums for each column (m bits)
  for (j = 0; j < m; j++){
    acc = 0;

    for (i = 0; i < 2; i++) {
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
    lt2[i] = LessThanPower();
    lt2[i].in <== out[i];
    // Ensure that each output bit times its LessThanPower component's output is the same as the output itself
    out[i] * lt2[i].out === out[i];
  }
}

// Template for Chunked Adder with Irregular Input Sizes
template ChunkedAdderIrregular(){
    // Define input signals for two arrays a and b
    signal input a[9];
    signal input b[6];
    // Define partial sum signals (9 bits)
    signal psum[9];
    // Define carry signals (9 + 1 bits)
    signal carry[10];
    // Define output signals (9 + 1 bits)
    signal output sum[10];

    // Calculate the power based on the specified base
    var power = 2 ** 85;

    // Calculate the partial sums for the first n bits
    for (var i = 0; i < 6 ; i++){
        psum[i] <== a[i] + b[i];
    }

    // For the remaining bits in a, just copy the value from a
    for (var i = 6; i < 9 ; i++){
        psum[i] <== a[i];
        // Ensure that each addition result is within range
        assert(psum[i] < power);
    }

    // Initialize the first carry as 0
    carry[0] <== 0;

    signal remainders[10];
    signal quotients[10];
    signal divideBaseTemp[10];

    component lt3[10];
    component lt4[10];

    // Perform addition and carry propagation
    for (var i = 0; i < 9; i++){
        var currentSum = psum[i] + carry[i];

        remainders[i] <-- currentSum % power; // modulo base, remainder
        divideBaseTemp[i] <-- remainders[i] \ power; // divide by base, quotient
        remainders[i] === divideBaseTemp[i] * power + remainders[i]; // ensure that the division is correct

        sum[i] <== remainders[i];

        quotients[i] <-- currentSum \ power;
        carry[i + 1] <== quotients[i];

        currentSum === carry[i + 1] * power + sum[i];

        // Ensure that sum[i] and carry[i + 1] are both below 2^base
        lt3[i] = LessThanPower();
        lt3[i].in <== sum[i];
        lt3[i].out === 1;

        lt4[i] = LessThanPower();
        lt4[i].in <== carry[i + 1];
        lt4[i].out === 1;
    }

    // The last output is the final carry
    sum[9] <== carry[9];

    // Create LessThanPower components to assert that the first and last outputs are 1
    component lt1 = LessThanPower();
    lt1.in <== sum[0];
    lt1.out === 1;

    component lt2 = LessThanPower();
    lt2.in <== sum[9];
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
