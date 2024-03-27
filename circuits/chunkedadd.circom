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

// Template for Chunked Adder for chunks of 85 bits for irregular chunk count.
// m: Chunks count for input a
// n: Chunks count for input b
// Assumes m > n
//
// For a chunked add of 3x85 bits chunks for a and 2x85 for b
//
// 1. Witness input
//
// a. a := [α, β, γ]
// b. b := [δ, ε]
//
// 2. Computed witnesses
//
// a. carry := [
//      0,
//      (α + δ) / 2^85,
//      (β + ε + (α + δ) / 2^85) / 2^85,
//      (γ + (β + ε + (α + δ) / 2^85) / 2^85) / 2^85
//    ]
// b. out := [
//      (α + δ) % 2^85,
//      (β + ε + carry[1]) % 2^85,
//      (γ + carry[2]) % 2^85,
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
template ChunkedAdderIrregular85(m, n){
  assert(m > n);

  // Calculate the total number of outputs based on inputs
  var i;
  var j;
  var numOutputs = calculateNumOutputs(m, 2, 85);
  var power =  2 ** 85;

  // Define input signal
  signal input a[m];
  // Define input signal
  signal input b[n];
  // Define carry signals for each output
  signal carry[numOutputs];
  // Define output signals (numOutputs bits)
  signal output out[numOutputs];

  // Create an array of IsInRange components for each input bit
  component lta[m];
  component ltb[n];
  component lt2[numOutputs];

  for (j = 0; j < m; j++) {
    lta[j] = IsInRange(85);
    lta[j].in <== a[j];
    lta[j].out === 1;
  }

  for (j = 0; j < n; j++) {
    ltb[j] = IsInRange(85);
    ltb[j].in <== a[j];
    ltb[j].out === 1;
  }

  // Initialize the first carry as 0
  carry[0] <== 0;

  // Add a and b up to the length of b (smaller one)
  for (i = 0; i < n; i++){
    out[i] <-- (a[i] + b[i] + carry[i]) % power;
    carry[i + 1] <-- (a[i] + b[i] + carry[i]) \ power;

    lt2[i] = IsInRange(85);
    lt2[i].in <== out[i];
    lt2[i].out === 1;

    carry[i + 1] * (carry[i + 1] - 1) === 0;
    a[i] + b[i] + carry[i] === carry[i + 1] * power + out[i];
  }

  // Propagate the carry of the addition up to the length of a
  for (i = n; i < m; i++){
    out[i] <-- (a[i] + carry[i]) % power;
    carry[i + 1] <-- (a[i] + carry[i]) \ power;

    lt2[i] = IsInRange(85);
    lt2[i].in <== out[i];
    lt2[i].out === 1;

    carry[i + 1] * (carry[i + 1] - 1) === 0;
    a[i] + carry[i] === carry[i + 1] * power + out[i];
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

// Define a function to calculate the number of outputs based on inputs
function calculateNumOutputs(m, n, base) {
  // Calculate the number of outputs using the following formula:
  // Number of outputs = m (size of larger input) +
  //                     (n \ base) (number of smaller input bits in groups of base bits) +
  //                     1 (additional output)
  return m + (n \ base) + 1;
}
