pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";

template LessThanPower(base) {
  signal input in;
  signal output out;

  out <-- 1 - ((in >> base) > 0);
    // Ensure that the right side of the <-- operator equals the left side
  assert(out == (1 - ((in >> base) > 0)));
 // Ensure that 'out' is either 0 or 1
  assert(out == 0 || out == 1);
}

template LessThanBounded(base) {
  signal input in[2];
  signal output out;

  component lt1 = LessThanPower(base);
  lt1.in <== in[0];

  component lt2 = LessThanPower(base);
  lt2.in <== in[1];
// Ensure that both values are less than 2^base
  assert(lt1.out == 1);
  assert(lt2.out == 1);
  
  out <-- in[0] < in[1];
  out * (out - 1) === 0;
}


component main = LessThanPower(252);