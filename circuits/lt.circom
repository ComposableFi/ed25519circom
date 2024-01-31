pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/compconstant.circom";

// Check if `in` is lesser than `2^85`, returning `1` if true; `0` otherwise.
template LessThanPower() {
    signal input in;
    signal output out;

    // decomposes the input into 254 bits
    component bits = Num2Bits_strict();
    in ==> bits.in;

    // compares the number with the base, adjusting the boolean result to the expected logic
    component comp = CompConstant(2**85 - 1);
    bits.out ==> comp.in;
    1 - comp.out ==> out;
}
