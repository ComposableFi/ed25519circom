pragma circom 2.0.0;
include "./lt.circom";
// Template for chunked binary subtraction
// k is assumed to be a positive, non-zero number
template ChunkedSub(k) {
  // Define arrays of length k representing the operands for subtraction
  signal input a[k];
  signal input b[k];

  component lta[k];
  component ltb[k];

   // Assert that each input value is within the specified range
   // Range check for input signals a[k] and b[k]
  for (var i = 0; i < k; i++) {
    lta[i] = LessThanPower(85);
    lta[i].in <== a[i];
    lta[i].out === 1;

    ltb[i] = LessThanPower(85);
    ltb[i].in <== b[i];
    ltb[i].out === 1;
  }

  // Define an array of length k representing the result of the subtraction
  signal output out[k];
  // Define a boolean signal indicating whether an underflow occurred during the subtraction
  signal output underflow;

  // Component for the first subtraction operation
  component unit0 = ModSub();
  unit0.a <== a[0];
  unit0.b <== b[0];
  out[0] <== unit0.out;

  // Array of components for the remaining subtraction operations
  component unit[k - 1];
  for (var i = 1; i < k; i++) {
    // Create a ModSubThree component for each element
    unit[i - 1] = ModSubThree();
    unit[i - 1].a <== a[i];
    unit[i - 1].b <== b[i];
    // Connect the borrow input based on the previous component's borrow
    if (i == 1) {
        unit[i - 1].c <== unit0.borrow;
    } else {
        unit[i - 1].c <== unit[i - 2].borrow;
    }
    out[i] <== unit[i - 1].out;
  }
  // Detect underflow by checking the borrow signal from the last component
  underflow <== unit[k - 2].borrow;
}

// Template for modular subtraction
template ModSub() {
  // Input signals representing the operands for subtraction
  signal input a;
  signal input b;

  // Assert that each input value is within the specified range
  component lta;
  component ltb;

  lta = LessThanPower(85);
  lta.in <== a;
  lta.out === 1;

  ltb = LessThanPower(85);
  ltb.in <== b;
  ltb.out === 1;

  // An output signal representing the result of the modular subtraction
  signal output out;
  // An output signal indicating whether a borrow occurred during the subtraction
  signal output borrow;
  // Component for performing a less-than comparison
  component lt = LessThanPower(85);
  // Calculate the subtraction result and connect it to the lt component
  lt.in <== a - b;
  // Calculate the borrow by inverting the lt component's output
  borrow <== 1 - lt.out;
  // Calculate the final result by adding the borrow-corrected subtraction to a
  out <== borrow * (1 << 85) + a - b;
}

// Define a template for modular subtraction with borrow detection
template ModSubThree() {
  // Input signals for the operands to subtract
  signal input a;
  signal input b;
  signal input c;

  // Assert that each input value is within the specified range

  component lta;
  component ltb;
  component ltc;

  lta = LessThanPower(85);
  lta.in <== a;
  lta.out === 1;

  ltb = LessThanPower(85);
  ltb.in <== b;
  ltb.out === 1;

  ltc = LessThanPower(85);
  ltc.in <== c;
  ltc.out === 1;

  // Output signals for the result and borrow detection
  signal output out;
  signal output borrow;

  // Component for performing a less-than comparison
  component it = LessThanPower(85);

  // Calculate the subtraction result and connect it to the lt component
  it.in <== a - b - c;

  // Calculate the borrow by inverting the lt component's output
  borrow <== 1 - it.out;

  // Calculate the final result by adding the borrow-corrected subtraction to a
  out <== borrow * (1 << 85) + a - b - c;
}
