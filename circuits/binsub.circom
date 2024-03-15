pragma circom 2.0.0;

include "binadd.circom";

// Computes the bit subtraction signal `out[0] := in[0] - in[1]`.
//
// Each input `in` should consist of a single bit, i.e., be binary values {0, 1}.
//
// The final output bit `out[nBits + 1]` represents the carry flag and will be set to `1` if the
// subtraction resulted in borrowing from the previous number representation. Consequently,
// the output signal `out` will comprise `nBits + 1` elements.

// MM for audit:
// Template to compute the subtraction of two binary numbers.
// The template takes two binary numbers as input and produces their difference as output.
// The inputs and output are represented as arrays of binary digits (bits), with the MSB (Most Significant Bit) at the highest index.
//
// nBits: Number of bits for each input binary number.
//
// The subtraction operation is performed by flipping the bits of the second input number (in[1]),
// adding 1 to the result to obtain the two's complement, and then adding it to the first input number (in[0]).
// This method leverages the BinAdd template for the addition operations involved in the subtraction process.
//
// The output array 'out' will contain 'nBits' bits for the difference, and an additional bit to indicate a borrow.
// If the subtraction results in a borrow, the additional bit (out[nBits]) will be set to 1, otherwise, it will be 0.

template BinSub(nBits) {
  // Ensure nBits is a non-negative integer
  assert(nBits >= 0);

  // Define two input arrays of nBits each, The input value is 0 or 1
  signal input in[2][nBits];

   // Define an output array of nBits+1
  signal output out[nBits + 1];

  var i;
  component add1ToFlipped = BinAdd(nBits);

  add1ToFlipped.in[0][0] <== 1 - in[1][0];
  add1ToFlipped.in[1][0] <== 1;
  for (i=1; i<nBits; i++) {
    add1ToFlipped.in[0][i] <== 1 - in[1][i];
    add1ToFlipped.in[1][i] <== 0;
  }

  component addWithComplement = BinAdd(nBits);
  for (i=0; i<nBits; i++) {
    addWithComplement.in[0][i] <== in[0][i];
    addWithComplement.in[1][i] <== add1ToFlipped.out[i];
  }

  for (i=0; i<nBits; i++) {
    out[i] <== addWithComplement.out[i];
  }
}
