pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template TestH2(n, m) {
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
  // msg -> 16 bits
  // S -> 255 bits + extra 1 bit
  // PointA -> 88 bits * 12
  // PointR -> 88 bits * 12
  component sha256 = Sha256(m * 2384);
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

  component hashNum0 = Bits2Num(128);
  component hashNum1 = Bits2Num(128);
  for(i=0; i<128; i++) {
    // 2nd half of sha256
    hashNum0.in[i] <== sha256.out[i];
    // log("In circom, hashNum0.in[i]:", hashNum0.in[i], "sha256.out[i]:", sha256.out[i]);
    // 1st half of sha256 
    hashNum1.in[i] <== sha256.out[i + 128];
  }

  log("hash[0]:", hash[0], " ,hashNum0.out:", hashNum0.out);
  log("hash[1]:", hash[1], " ,hashNum1.out:", hashNum1.out);
  // hash[0] is the first half of sha256 as decimal number
  hash[0] === hashNum0.out;
  // hash[1] is the second half of sha256 as decimal number
  hash[1] === hashNum1.out;
}

// 4 messages each contain 16 bits
// n = 16, m = 4 in this example
// component main {public [msg, S, PointA, PointR]} = BatchVerify(16, 4);
// component main {public [msg, S]} = Ed25519Verifier(16);
// component main {public [hash]} = TestH2(16, 4);