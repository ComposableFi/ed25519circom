pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";

// Define a template called "LessThanPower" that checks if a binary number is less than 2^base
template LessThanPower(base) {
  // Input signal representing the binary number to be checked
  signal input in;
  // Output signal: 1 if the input is less than 2^base, 0 otherwise
  signal output out;

  signal temp;

  // Calculate whether the input number is less than 2^base
  // If (in >> base) is greater than 0, it means the input is greater than or equal to 2^base, so we subtract 1 to get 0, otherwise we get 1.
  temp <-- 1 - ((in >> base) > 0);

  // Ensure that 'out' is either 0 or 1
  assert(temp == 0 || temp == 1);
  temp * (temp - 1) === 0;

  out <== temp;
}

// Define a template for comparing two values and determining if the first is less than the second, bounded by a base value.
template LessThanBounded(base) {
  // Input signals for two values to be compared
  signal input in[2]; // Array with 2 input values
  // Output signal indicating if in[0] is less than in[1]
  signal output out;

  // Create components for less-than comparisons for each input value
  component lt1 = LessThanPower(base);
  lt1.in <== in[0];
  lt1.out === 1; // Check if the first input is less than 2^base

  component lt2 = LessThanPower(base);
  lt2.in <== in[1];
  lt2.out === 1; // Check if the second input is less than 2^base

  // Determine if in[0] is less than in[1]
  signal compare;
  compare <-- in[0] < in[1];

  // Ensure that 'out' is either 0 or 1
  assert(compare == 0 || compare == 1);
  compare * (compare - 1) === 0;

  out <== compare;
}
