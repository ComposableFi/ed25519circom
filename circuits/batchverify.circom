pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template BatchVerify(n, m) {
  // 2 decimal numbers representing the sha256 hash
  // hash[0] is the first half, from left to middle
  // hash[1] is the second half, from middle to right
  signal input hash[2];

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

  // number of valid signatures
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

  // verify sha256 of the message
  // msg -> 16 bits -> 896 bits
  // S -> 255 bits + extra 1 bit
  // PointA -> 88 bits * 12 = 1056 bits
  // PointR -> 88 bits * 12 = 1056 bits
  // component sha256 = Sha256(m * 2384);
  component sha256 = Sha256(m * 3264);
  var count = 0;
  for (i=0; i<m; i++) {
    for (j=0; j<n; j++) {
      // msg
      sha256.in[count] <== msg[i][j];
      count += 1;
    }
  }
  for (i=0; i<m; i++) {
    // add addition bit
    sha256.in[count] <== 0;
    count += 1;
    for (j=0; j<255; j++) {
      // S
      sha256.in[count] <== S[i][j];
      count += 1;
    }
  }

  var x;
  // PointA
  component num2bits88A[m * 4 * 3];
  var num2bitsCount = 0;
  for (i=0; i<m; i++) {
    for (j=0; j<4; j++) {
      for (k=0; k<3; k++) {
        num2bits88A[num2bitsCount] = Num2Bits(88);
        num2bits88A[num2bitsCount].in <== PointA[i][j][k];
        for (x=87; x>=0; x--) {
          sha256.in[count] <== num2bits88A[num2bitsCount].out[x];
          count += 1;
        }
        num2bitsCount += 1;
      }
    }
  }

  // PointR
  component num2bits88R[m * 4 * 3];
  num2bitsCount= 0;
  for (i=0; i<m; i++) {
    for (j=0; j<4; j++) {
      for (k=0; k<3; k++) {
        num2bits88R[num2bitsCount] = Num2Bits(88);
        num2bits88R[num2bitsCount].in <== PointR[i][j][k];
        for (x=87; x>=0; x--) {
          sha256.in[count] <== num2bits88R[num2bitsCount].out[x];
          count += 1;
        }
        num2bitsCount +=1;
      }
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

  component hashNum0 = Bits2Num(128);
  component hashNum1 = Bits2Num(128);
  for(i=0; i<128; i++) {
    // 2nd half of sha256
    hashNum0.in[i] <== sha256.out[i];
    // 1st half of sha256 
    hashNum1.in[i] <== sha256.out[i + 128];
  }

  component verifiedNum = Bits2Num(m);
  for (i=0; i<m; i++) {
    verifiedNum.in[i] <== verifiers[i].out;
  }
  // hash[0] is the first half of sha256 as decimal number
  hash[0] === hashNum0.out;
  // hash[1] is the second half of sha256 as decimal number
  hash[1] === hashNum1.out;
  verified <== verifiedNum.out;
}

// 4 messages each contain 16 bits
// n = 16, m = 4 in this example
// component main {public [msg, S, PointA, PointR]} = BatchVerify(16, 4);
// component main {public [msg, S]} = Ed25519Verifier(16);
component main {public [hash]} = BatchVerify(896, 32);



// below output hash[2] as 128 bits decimal representation of sha256
// verified the number of valid signatures

// pragma circom 2.0.0;

// include "./verify.circom";
// include "../node_modules/circomlib/circuits/gates.circom";
// include "../node_modules/circomlib/circuits/sha256/sha256.circom";
// include "../node_modules/circomlib/circuits/bitify.circom";

// template BatchVerify(n, m) {
//   // m messages each contain n bits
//   signal input msg[m][n];

//   // m signatures, each contain
//   // first 255 bits of the last 256 bits of the signature (LSB to MSB)
//   signal input S[m][255];

//   // m PointA, 
//   // each is a point representing the public key on the elliptic curve
//   // encoded in base 2^85
//   signal input PointA[m][4][3];
//   // m PointR, 
//   // each is the point representing the R8 value on the elliptic curve
//   // encoded in base 2^85
//   signal input PointR[m][4][3];

//   signal output hash[2];
//   signal output verified;

//   var i;
//   var j;
//   var k;

//   // Ensure that the msg input contains valid binary data (bytes)
//   for (i = 0; i < m; i++) {
//     for (j = 0; j < n; j++) {
//       assert(msg[i][j] >= 0 && msg[i][j] <= 255);
//     }
//   }

//   // verify sha256 of the message
//   // msg -> 16 bits
//   // S -> 255 bits + extra 1 bit
//   // PointA -> 88 bits * 12
//   // PointR -> 88 bits * 12
//   component sha256 = Sha256(m * 2384);
//   var count = 0;
//   for (i=0; i<m; i++) {
//     for (j=0; j<n; j++) {
//       // msg
//       sha256.in[count] <== msg[i][j];
//       count += 1;
//     }
//   }
//   for (i=0; i<m; i++) {
//     // add addition bit
//     sha256.in[count] <== 0;
//     count += 1;
//     for (j=0; j<255; j++) {
//       // S
//       sha256.in[count] <== S[i][j];
//       count += 1;
//     }
//   }

//   var x;
//   // PointA
//   component num2bits88A[m * 4 * 3];
//   var num2bitsCount = 0;
//   for (i=0; i<m; i++) {
//     for (j=0; j<4; j++) {
//       for (k=0; k<3; k++) {
//         num2bits88A[num2bitsCount] = Num2Bits(88);
//         num2bits88A[num2bitsCount].in <== PointA[i][j][k];
//         for (x=87; x>=0; x--) {
//           sha256.in[count] <== num2bits88A[num2bitsCount].out[x];
//           count += 1;
//         }
//         num2bitsCount += 1;
//       }
//     }
//   }

//   // PointR
//   component num2bits88R[m * 4 * 3];
//   num2bitsCount= 0;
//   for (i=0; i<m; i++) {
//     for (j=0; j<4; j++) {
//       for (k=0; k<3; k++) {
//         num2bits88R[num2bitsCount] = Num2Bits(88);
//         num2bits88R[num2bitsCount].in <== PointR[i][j][k];
//         for (x=87; x>=0; x--) {
//           sha256.in[count] <== num2bits88R[num2bitsCount].out[x];
//           count += 1;
//         }
//         num2bitsCount +=1;
//       }
//     }
//   }

//   // Components for individual verifiers
//   component verifiers[m];
//   for (i=0; i<m; i++) {
//     verifiers[i] = Ed25519Verifier(n);
//   }

//     for (i=0; i<m; i++) {
//       for (j=0; j<n; j++) {
//         verifiers[i].msg[j] <== msg[i][j];
//       }
//       for (j=0; j<255; j++) {
//         // Ensure that the S input is boolean
//         assert(S[i][j] == 0 || S[i][j] == 1);
//         verifiers[i].S[j] <== S[i][j];
//       }

//       for (j=0; j<4; j++) {
//         for (k=0; k<3; k++) {
//           // Ensure that PointA and PointR are valid curve points
//           // Check that the coordinates are non-negative
//           assert(PointA[i][j][k] >= 0);
//           assert(PointR[i][j][k] >= 0);

//           verifiers[i].PointA[j][k] <== PointA[i][j][k];
//           verifiers[i].PointR[j][k] <== PointR[i][j][k];
//         }
//       }
//   }

//   component hashNum1 = Bits2Num(128);
//   component hashNum2 = Bits2Num(128);
//   for(i=0; i<128; i+=8) {
//     for(j=0; j<8; j++) {
//       hashNum1.in[i + j] <== sha256.out[i + (7-j)];
//       hashNum2.in[i + j] <== sha256.out[i + (7-j) + 128];
//     }
//   }

//   component verifiedNum = Bits2Num(m);
//   for (i=0; i<m; i++) {
//     verifiedNum.in[i] <== verifiers[i].out;
//   }

//   hash[0] <== hashNum1.out;
//   hash[1] <== hashNum2.out;
//   verified <== verifiedNum.out;
// }

// // 4 messages each contain 16 bits
// // n = 16, m = 4 in this example
// // component main {public [msg, S, PointA, PointR]} = BatchVerify(16, 4);
// // component main {public [msg, S]} = Ed25519Verifier(16);
// component main = BatchVerify(16, 4);

// example for n = 128, m = 64
// component main  {public [msg,S, PointA, PointR} = BatchVerify(128, 64);


// pragma circom 2.0.0;

// include "./verify.circom";
// include "../node_modules/circomlib/circuits/gates.circom";
// include "../node_modules/circomlib/circuits/sha256/sha256.circom";
// // include "../node_modules/circomlib/circuits/sha256/shift.circom";
// include "../node_modules/circomlib/circuits/bitify.circom";

// template BatchVerify(m, n) {
//   // m messages each contain n bits
//   signal input msg[m][n];
//   // m public keys, each contain 256 bits
//   signal input A[m][256];
//   // m R8, each contain 256 bits
//   // each R8 is the first 256 bits of the signature (LSB to MSB)
//   signal input R8[m][256];
//   // m S, each contain 255 bits
//   // each S is the first 255 bits of the last 256 bits of the signature (LSB to MSB)  
//   signal input S[m][255];
//   // m PointA, each is the point representing the public key on the elliptic curve 
//   // encoded in base 2^85
//   signal input PointA[m][4][3];
//   // m PointR, each is the point representing the R8 value on the elliptic curve 
//   // encoded in base 2^85
//   signal input PointR[m][4][3];

//   signal output hash[2];
//   signal output verified;

//   var i;
//   var j;
//   var k;

//   component verifiers[m];
//   component sha256 = Sha256(256 * m);
//   for (i=0; i<m; i++) {
//     verifiers[i] = Ed25519Verifier(n);
//   }

//   for (i=0; i<m; i++) {
//     for (j=0; j<n; j++) {
//       verifiers[i].msg[j] <== msg[i][j];
//     }
//     for (j=0; j<255; j++) {
//       verifiers[i].A[j] <== A[i][j];
//       verifiers[i].R8[j] <== R8[i][j];
//       verifiers[i].S[j] <== S[i][j];
//     }
//     verifiers[i].A[255] <== A[i][255];
//     verifiers[i].R8[255] <== R8[i][255];

//     for (j=0; j<4; j++) {
//       for (k=0; k<3; k++) {
//         verifiers[i].PointA[j][k] <== PointA[i][j][k];
//         verifiers[i].PointR[j][k] <== PointR[i][j][k];
//       }
//     }

//     for (j=0; j<256; j+=8) {
//       for(k=0; k<8; k++) {
//         sha256.in[i * 256 + j + k] <== A[i][j + (7 - k)];
//       }
//     }
//   }

//   component hashNum1 = Bits2Num(128);
//   component hashNum2 = Bits2Num(128);
//   for(i=0; i<128; i+=8) {
//     for(j=0; j<8; j++) {
//       hashNum1.in[i + j] <== sha256.out[i + (7-j)];
//       hashNum2.in[i + j] <== sha256.out[i + (7-j) + 128];
//     }
//   }

//   component verifiedNum = Bits2Num(m);
//   for (i=0; i<m; i++) {
//     verifiedNum.in[i] <== verifiers[i].out;
//   }

//   hash[0] <== hashNum1.out;
//   hash[1] <== hashNum2.out;
//   verified <== verifiedNum.out;
// }
// // 4 msg each contain 16 bits
// // with R8[4][255]
// component main = {public [msg[4][16], A[4][256], R8[4][256], S[4][255], PointA[4][4][3], PointR[4][4][3]]} BatchVerify(16, 4);


