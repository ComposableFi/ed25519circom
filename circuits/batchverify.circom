pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template BatchVerify(n, m) {
  // m messages each contain n bits
  signal input msg[m][n];

  // m signatures, each contain
  // first 255 bits of the last 256 bits of the signature (LSB to MSB)
  signal input S[m][255];

  // m PointA, 
  // each is a point representing the public key on the elliptic curve
  // encoded in base 2^85
  signal input PointA[m][4][3];
  // m PointR, 
  // each is the point representing the R8 value on the elliptic curve
  // encoded in base 2^85
  signal input PointR[m][4][3];

  signal output verified;

  var i;
  var j;
  var k;

  // Ensure that the msg input contains valid binary data (bytes)
  for (i = 0; i < m; i++) {
    for (j = 0; j < n; j++) {
      assert(msg[i][j] >= 0 && msg[i][j] <= 255);
    }
  }

  // Components for individual verifiers
  component verifiers[m];
  for (i=0; i<m; i++) {
    verifiers[i] = Ed25519Verifier(n);
  }

    for (i=0; i<m; i++) {
      for (j=0; j<n; j++) {
        verifiers[i].msg[j] <== msg[i][j];
      }
      for (j=0; j<255; j++) {
        // Ensure that the S input is boolean
        assert(S[i][j] == 0 || S[i][j] == 1);
        verifiers[i].S[j] <== S[i][j];
      }

      for (j=0; j<4; j++) {
        for (k=0; k<3; k++) {
          // Ensure that PointA and PointR are valid curve points
          // Check that the coordinates are non-negative
          assert(PointA[i][j][k] >= 0);
          assert(PointR[i][j][k] >= 0);

          verifiers[i].PointA[j][k] <== PointA[i][j][k];
          verifiers[i].PointR[j][k] <== PointR[i][j][k];
        }
      }
  }

  component verifiedNum = Bits2Num(m);
  for (i=0; i<m; i++) {
    verifiedNum.in[i] <== verifiers[i].out;
  }

  verified <== verifiedNum.out;
}

// 4 messages each contain 16 bits
// n = 16, m = 4 in this example
component main {public [msg, S, PointA, PointR]} = BatchVerify(16, 4);
// component main {public [msg, S]} = Ed25519Verifier(16);

// example for n = 128, m = 64
// component main  {public [msg,S, PointA, PointR} = BatchVerify(128, 64);
