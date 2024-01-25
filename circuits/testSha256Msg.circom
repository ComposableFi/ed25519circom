pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template TestSha256Msg(n, m) {
  signal input sha256In[256];
  // m messages each contain n bits
  signal input msg[m][n];
  // m signatures, each contain
  // first 255 bits of the last 256 bits of the signature (LSB to MSB)
  signal input S[m][255];

  // m PointA, 
  // each is a point representing the public key on the elliptic curve
  // encoded in base 2^85
  signal input PointA[m][4][3];

  var i;
  var j;
  var k;

  // 1. by sha256.circom
  // component sha256 = Sha256(m * 272);
  component sha256 = Sha256(m * 1328);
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

    // test Num2Bits
    // component num2bits88_2 = Num2Bits(8);
    // log("1 in bits:");
    // num2bits88_2.in <== 11;
    // for (x=7; x>=0; x--) {
    //   log(num2bits88_2.out[x]);
    // }

  sha256In === sha256.out;
}

// component main {public [sha256In]} = TestSha256Msg(16, 4);
