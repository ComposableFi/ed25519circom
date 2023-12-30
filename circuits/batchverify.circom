/* comment out for now,since this assumes each message has the same length
 * m messages each contain n bytes
 * which is not realistic for our use case
 * in reality, each message will have a different length

pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template BatchVerify(n, m) {
  // m messages each contain n bytes
  signal input msg[m][n];

  // Input signals for public keys and verification-related data
  signal input S[m][255];

  signal input PointA[m][4][3];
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

// 4 messages each contain 16 bytes
component main = BatchVerify(16, 4);
*/


/* 
  * m messages with variable lengths
*/

pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template BatchVerify(m) {
  // m messages with variable lengths
  signal input msg[m];
  signal input msgLengths[m];

  // Input signals for public keys and verification-related data
  signal input S[m][255];
  signal input PointA[m][4][3];
  signal input PointR[m][4][3];

  signal output verified;

  var i;
  var j;
  var k;

  // Ensure that the msgLengths input contains valid lengths
  for (i = 0; i < m; i++) {
    assert(msgLengths[i] > 0);
  }

  // Components for individual verifiers
  component verifiers[m];
  for (i = 0; i < m; i++) {
    verifiers[i] = Ed25519Verifier(msgLengths[i]);
    for (j = 0; j < msgLengths[i]; j++) {
      // Ensure that the msg input contains valid binary data (bytes)
      assert(msg[i][j] >= 0 && msg[i][j] <= 255);
      verifiers[i].msg[j] <== msg[i][j];
    }
    for (j = 0; j < 255; j++) {
      // Ensure that the S input is boolean
      assert(S[i][j] == 0 || S[i][j] == 1);
      verifiers[i].S[j] <== S[i][j];
    }
    for (j = 0; j < 4; j++) {
      for (k = 0; k < 3; k++) {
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
  for (i = 0; i < m; i++) {
    verifiedNum.in[i] <== verifiers[i].out;
  }

  verified <== verifiedNum.out;
}

component main = BatchVerify(4);
