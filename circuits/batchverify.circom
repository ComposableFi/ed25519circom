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
component main {public [msg, S, PointA, PointR]} = BatchVerify(16, 4);




/* this code works
 * needs to re-org input.json data to match the format
 * this is the version that assumes each message has a different length
 * m messages each contain n1, n2, n3, n4 bytes respectively
 * where n1, n2, n3, n4 are constants
 
 
pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";


// max_length is the maximum length of a message

template BatchVerify(m, n1, n2, n3, n4) {
  // array of m messages, each of variable length
  // assuming 128 is the maximum length of a message
  signal input msg[m][128]; 
  // array of length of each message corresponding to msg[m]
  signal input msgLength[m];

  // Input signals for public keys and verification-related data
  signal input S[m][255];
  signal input PointA[m][4][3];
  signal input PointR[m][4][3];

  var intermediate[4] = [n1, n2, n3, n4];

  signal output verified;
 

  var i;
  var j;
  var k;

  // Ensure that the msg input contains valid binary data (bytes) of variable lengths
  for (i = 0; i < m; i++) {
    for (j = 0; j < intermediate[i]; j++) {
      assert(msg[i][j] >= 0 && msg[i][j] <= 255);
    }
  }

  // Components for individual verifiers
  component verifiers[m];


  for (i = 0; i < m; i++) {
    // Re-assemble each message of variable length and feed it to the verifier
    verifiers[i] = Ed25519Verifier(intermediate[i]);

    for (j = 0; j < intermediate[i]; j++) {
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

// Pass the number of messages 'm' to the BatchVerify template
component main = BatchVerify(4,16,32,64,128); // Change the value to match the number of messages you want to verify

*/


/* this attempt didn't work
 * need to figute out how to get the length of each message
 * from the msgLength[m]

pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

  
template BatchVerify(m) {
  // array of m messages, each of variable length
  // assuming 128 is the maximum length of a message
  signal input msg[m][128]; 
  // array of length of each message corresponding to msg[m]
  signal input msgLength[m];

  // Input signals for public keys and verification-related data
  signal input S[m][255];
  signal input PointA[m][4][3];
  signal input PointR[m][4][3];


  signal output verified;
 

  var i;
  var j;
  var k;


  // Ensure that the msg input contains valid binary data (bytes) of variable lengths
  for (i = 0; i < m; i++) {
    for (j = 0; j < msgLength[i]; j++) {
      assert(msg[i][j] >= 0 && msg[i][j] <= 255);
    }
  }

  // Components for individual verifiers
  component verifiers[m];


  for (i = 0; i < m; i++) {
    // Re-assemble each message of variable length and feed it to the verifier
    verifiers[i] = Ed25519Verifier(msgLength[i]);

    for (j = 0; j < msgLength[i]; j++) {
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

// Pass the number of messages 'm' to the BatchVerify template
component main = BatchVerify(4); // Change the value to match the number of messages you want to verify

*/
