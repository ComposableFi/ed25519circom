pragma circom 2.0.0;

include "./range.circom";

// Template for Chunked Adder for chunks of 85 bits
// m: Chunks count
//
// For a chunked add of 3x85 bits chunks
//
// 1. Witness input
//
// a. a := [α, β, γ]
// b. b := [δ, ε, ϝ]
//
// 2. Computed witnesses
//
// a. carry := [
//      0,
//      (α + δ) / 2^85,
//      (β + ε + (α + δ) / 2^85) / 2^85,
//      (γ + ϝ + (β + ε + (α + δ) / 2^85) / 2^85) / 2^85
//    ]
// b. out := [
//      (α + δ) % 2^85,
//      (β + ε + carry[1]) % 2^85,
//      (γ + ϝ + carry[2]) % 2^85,
//      carry[3]
//    ]
//
// 3. Constraints
//
// a. for i, a[i] < 2^85 && b[i] < 2^85
// b. for i, carry[i] is boolean
// c. for i, out[i] < 2^85
// d. for i, a[i] + b[i] + carry[i] === carry[i + 1] * 2^85 + out[i]
//
// - Constraint `3.a` will assert that all inputs are in range.
// - Constraint `3.b` will enforce the rule that the addition of two
// fixed-length bit numbers can only generate booleans as carry.
// - Constraint `3.c` will enforce that `out` is in range.
// - Constraint `3.d` will satisfy the chunk addition equation. Note that
// illegal overflow isn't possible since the carry is boolean and all arguments
// are in range.
// - The output will contain an additional element, compared to the input
// chunks length, reserved for the carry.
template ChunkedAdd85(m){
  assert(m > 0);

  // Calculate the total number of outputs based on inputs
  var n = 2;
  var numOutputs = calculateNumOutputs(m, n, 85);
  var i;
  var j;
  var power =  2 ** 85;

  // Define input signal
  signal input a[m];
  // Define input signal
  signal input b[m];
  // Define carry signals for each output
  signal carry[numOutputs];
  // Define output signals (numOutputs bits)
  signal output out[numOutputs];

  // Create an array of IsInRange components for each input bit
  component lt1[n][m];
  component lt2[numOutputs];

  for (j = 0; j < m; j++) {
    lt1[0][j] = IsInRange(85);
    lt1[0][j].in <== a[j];
    lt1[0][j].out === 1;

    lt1[1][j] = IsInRange(85);
    lt1[1][j].in <== b[j];
    lt1[1][j].out === 1;
  }

  // Initialize the first carry as 0
  carry[0] <== 0;

  // Perform the addition and carry propagation
  // reference:
  // https://docs.circom.io/circom-language/basic-operators/#examples-using-operators-from-the-circom-library

  for (i = 0; i < m; i++){
    out[i] <-- (a[i] + b[i] + carry[i]) % power;
    carry[i + 1] <-- (a[i] + b[i] + carry[i]) \ power;

    lt2[i] = IsInRange(85);
    lt2[i].in <== out[i];
    lt2[i].out === 1;

    carry[i + 1] * (carry[i + 1] - 1) === 0;
    a[i] + b[i] + carry[i] === carry[i + 1] * power + out[i];
  }

  // Continue carry propagation for the remaining outputs
  for (i = m; i < numOutputs-1; i++) {
    out[i] <-- carry[i] % power;
    carry[i + 1] <-- carry[i] \ power;

    lt2[i] = IsInRange(85);
    lt2[i].in <== out[i];
    lt2[i].out === 1;

    // constrain the computation to be correct
    carry[i + 1] * (carry[i + 1] - 1) === 0;
    carry[i] * power === carry[i + 1] + out[i];
  }

  // The last output is the final carry
  out[numOutputs-1] <== carry[numOutputs-1];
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
    component lt5[m + 1];

    // Perform addition and carry propagation
    for (var i = 0; i < m; i++){
        var currentSum = psum[i] + carry[i];

        sum[i] <-- currentSum % power; // modulo base, remainder
        carry[i + 1] <-- currentSum \ power; // divide by base, quotient

        // assert the carry is computed correctly
        psum[i] + carry[i] === carry[i + 1] * power + sum[i];

        // check for carry
        lt4[i] = IsInRange(85);
        lt4[i].in <== carry[i + 1];
        lt4[i].out === 1;

        // check for sum
        lt5[i] = IsInRange(85);
        lt5[i].in <== sum[i];
        lt5[i].out === 1;
    }

    // The last output is the final carry
    sum[m] <== carry[m];

    // Create IsInRange components to assert that the first and last outputs are 1
    component lt1 = IsInRange(85);
    lt1.in <== sum[0];
    lt1.out === 1;

    component lt2 = IsInRange(85);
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
