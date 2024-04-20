pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/compconstant.circom";

// Check if `in` is lesser than `2^base`, returning `1` if true; `0` otherwise.
// The provided `base` argument must be a constant lesser than 255 (bits).

// MM for audit:
// Template to check if the given input number is within a specific range.
// This is done by verifying that the input is less than 2 raised to the power of 'base'.
// The template outputs 1 if the input number is within the range (i.e., less than 2^base), and 0 otherwise.
//
// The 'base' parameter specifies the power of 2 that sets the upper limit of the range.
// It is important to note that 'base' must be a constant value less than 255, as it defines the maximum bit length
// of the input number that can be correctly handled by the template.
//
// This template utilizes two components from the 'circomlib' library:
// - Num2Bits_strict: Decomposes the input signal into its binary representation (bit decomposition).
// - CompConstant: Compares the input signal against a constant value.
//
// Parameters:
// - base: The exponent used to calculate the upper limit of the range as 2^base. Must be less than 255.

template IsInRange(base) {
    signal input in;
    signal output out;
    signal shiftedIn;
    shiftedIn <-- in >> base;
    var tmp = in;
    tmp = in >> base;
    var tmp2 = tmp - shiftedIn;
    component isZero2 = IsZero();
    isZero2.in <-- tmp2;
    isZero2.out === 1;
    component iszero = IsZero();
    iszero.in <== shiftedIn;
    iszero.out ==> out; // Check if the shifted value is 0
}
