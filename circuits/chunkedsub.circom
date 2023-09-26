pragma circom 2.0.0;
include "./lt.circom";

template ChunkedSub(k, base) {
  // Define arrays of length k representing the operands for subtraction
  signal input a[k];
  signal input b[k];
  // Define an array of length k representing the result of the subtraction
  signal output out[k];
  // Define a boolean signal indicating whether an underflow occurred during the subtraction
  signal output underflow;

  // Component for the first subtraction operation
  component unit0 = ModSub(base);
  unit0.a <== a[0];
  unit0.b <== b[0];
  out[0] <== unit0.out;

  // Array of components for the remaining subtraction operations
  component unit[k - 1];
  for (var i = 1; i < k; i++) {
    // Create a ModSubThree component for each element
    unit[i - 1] = ModSubThree(base);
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

template ModSub(base) {
  // Input signals representing the operands for subtraction
  signal input a;
  signal input b;
  // An output signal representing the result of the modular subtraction
  signal output out;
  // An output signal indicating whether a borrow occurred during the subtraction
  signal output borrow;
  // Component for performing a less-than comparison
  component lt = LessThanPower(base);
  // Calculate the subtraction result and connect it to the lt component
  lt.in <== a - b;
  // Calculate the borrow by inverting the lt component's output
  borrow <== 1 - lt.out;
  // Calculate the final result by adding the borrow-corrected subtraction to a
  out <== borrow * (1 << base) + a - b;
}

// Define a template for modular subtraction with borrow detection
template ModSubThree(base) {
  // Input signals for the operands to subtract
  signal input a;
  signal input b;
  signal input c;

  // Assert that the input values satisfy the condition for valid subtraction
  assert(a - b - c + (1 << base) >= 0);

  // Output signals for the result and borrow detection
  signal output out;
  signal output borrow;

  // signal b_plus_c;
  // b_plus_c <== b + c;

  // Component for performing a less-than comparison
  component it = LessThanPower(base);

  // Calculate the subtraction result and connect it to the lt component
  it.in <== a- b - c;

  // Calculate the borrow by inverting the lt component's output
  borrow <== 1 - it.out;
  
  // Calculate the final result by adding the borrow-corrected subtraction to a
  out <== borrow * (1 << base) + a - b - c;

  // component lt = LessThanBounded(base+1);
  // lt.in[0] <== a;
  // lt.in[1] <== b_plus_c;
  // borrow <== lt.out;
  // out <== borrow * (1 << base) + a - b_plus_c;
}