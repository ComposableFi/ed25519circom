pragma circom 2.0.0;

include "chunkedmul.circom";
include "modulus.circom";
include "modinv.circom";
include "range.circom";

template PointVerify() {
  var base = 85;
  var d[3] = [2232119870121729142126755, 4588882331281594726377994, 24787023429535526392377808];

  signal input P[4][3];

  component range[4][3];
  for (var i = 0; i < 4; i++) {
    for (var j = 0; i < 3; i++) {
      range[i][j] = IsInRange(85);
      range[i][j].in <== P[i][j];
      range[i][j].out === 1;
    }
  }

  component z_inv = BigModInv();
  for (var i = 0; i < 3; i++) {
    z_inv.in[i] <== P[2][i];
  }

  component x = ChunkedMul(3, 3, base);
  component y = ChunkedMul(3, 3, base);
  component t = ChunkedMul(3, 3, base);
  for (var i = 0; i < 3; i++) {
    x.in1[i] <== P[0][i];
    x.in2[i] <== z_inv.out[i];

    y.in1[i] <== P[1][i];
    y.in2[i] <== z_inv.out[i];

    t.in1[i] <== P[3][i];
    t.in2[i] <== z_inv.out[i];
  }

  component xy = ChunkedMul(6, 6, base);
  for (var i = 0; i < 6; i++) {
    xy.in1[i] <== x.out[i];
    xy.in2[i] <== y.out[i];
  }

  // x = X/Z, y = Y/Z, xy = T/Z
  component mod_xy = ModulusWith25519Chunked51(6);
  component mod_t = ModulusWith25519Chunked51(6);
  for (var i = 0; i < 6; i++) {
    mod_xy.in[i] <== xy.out[i];
    mod_t.in[i] <== t.out[i];
  }
  for (var i = 0; i < 3; i++) {
    mod_xy.out[i] === mod_t.out[i];
  }
}
