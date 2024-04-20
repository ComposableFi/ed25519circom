pragma circom 2.0.0;

include "./range.circom";

// Template for Chunked Binary Subtraction for chunks of 85 bits
// k: Chunks count
//
// For a chunked subtraction of 3x85 bits chunks
//
// 1. Witness input
//
// a. a := [α, β, γ]
// b. b := [δ, ε, ϝ]
//
// 2. Internal witnesses
//
// a. borrow := [
//      0,
//      !IsInRange85(α - δ),
//      !IsInRange85(β - ε),
//      !IsInRange85(γ - ϝ)
//    ]
//
// 2. Computed witnesses
//
// a. out := [
//      (borrow[1] * 2^85 + α - δ),
//      (borrow[2] * 2^85 + β - ε - borrow[1]),
//      (borrow[3] * 2^85 + γ - ϝ - borrow[2])
//    ]
// b. underflow := borrow[3]
//
// 3. Constraints
//
// a. for i, a[i] < 2^85 && b[i] < 2^85
//
// - Constraint `3.a` will assert that all inputs are in range.
// - Note that the output will always be correct since the underflow flag
// covers the entire range of potential outcomes from the subtraction
// operation.
template ChunkedSub85(k) {
  assert(k > 0);

  var power = 2 ** 85;

  signal input a[k];
  signal input b[k];

  signal output out[k];
  signal output underflow;

  component lta[k];
  component ltb[k];

  // range check the inputs
  for (var i = 0; i < k; i++) {
    lta[i] = IsInRange(85);
    lta[i].in <== a[i];
    lta[i].out === 1;

    ltb[i] = IsInRange(85);
    ltb[i].in <== b[i];
    ltb[i].out === 1;
  }

  signal borrow[k+1];
  component range[k];

  // the first iteration doesn't have a borrow
  borrow[0] <== 0;

  for (var i = 0; i < k; i++) {
    // set the borrow for the next iteration, if out of range/underflow
    range[i] = IsInRange(85);
    range[i].in <== a[i] - b[i] - borrow[i];
    borrow[i + 1] <== 1 - range[i].out;

    // compute the expected value considering the borrows
    out[i] <== borrow[i + 1] * power + a[i] - b[i] - borrow[i];
  }

  // the underflow will be returned only if the last iteration required a
  // borrow
  underflow <== borrow[k];
}
