pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";
// include "../node_modules/circomlib/circuits/binsum.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

// Define a template called "LessThanPower" that checks if a binary number is less than 2^base
// template LessThanPower(base) {
//   // Input signal representing the binary number to be checked
//   signal input in;
//   // Output signal: 1 if the input is less than 2^base, 0 otherwise
//   signal output out;
//   out <-- 1 - ((in >> base) > 0);
//   out * (out - 1) === 0; 
// }

template LessThanPower(base) {
    signal input in;
    signal output out;

    signal shiftedIn;
    shiftedIn <-- in >> base; // Calculate in shifted by base bits

    // constrain shiftedIn to in;
    // slow down the circuit by adding a check
    // but we have to somehow constrain shiftedIn to in
    signal check_v;
    component lessThan = LessThan(base+1);
    check_v <== shiftedIn*2**base; 
    // use circomlib LessThan to check that (in - check_v) < 2**base
    lessThan.in[0] <== in - check_v;
    lessThan.in[1] <== 2**base;    
    lessThan.out === 1;

    component iszero = IsZero();
    iszero.in <== shiftedIn;
    iszero.out ==> out; // Check if the shifted value is 0

    // signal intermediate;
    // component lt = LessThan(252);
    // lt.in[0] <== 0;
    // lt.in[1] <== shiftedIn;
    // lt.out ==> intermediate; 
    // out <== 1 - intermediate; 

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

  component lessThan = LessThan(base+1);
  lessThan.in[0] <== in[0];
  lessThan.in[1] <== in[1];    
  lessThan.out ==> out;

  // out <-- in[0] < in[1];
  // out * (out - 1) === 0;
}
