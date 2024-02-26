pragma circom 2.0.0;

include "./verify.circom";
include "../node_modules/circomlib/circuits/gates.circom";
include "../node_modules/circomlib/circuits/sha256/sha256.circom";
// include "../node_modules/circomlib/circuits/bitify.circom";

template TestH2PublicKeys(n, m) {
  // 2 decimal numbers representing the sha256 hash
  // hash[0] is the first half, from left to middle
  // hash[1] is the second half, from middle to right
  signal input hash[2];

  // m messages each contain n bits
  signal input msg[m][n];

  // m public keys
  signal input publicKeys[m][256];

  // m signatures, each contain
  // first 255 bits of the last 256 bits of the signature (LSB to MSB)
  signal input S[m][256];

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
  // msg -> 896 bits
  // public key -> 256 bits
  // S -> 255 bits + extra 1 bit
  component sha256 = Sha256(m * 1408);
  var count = 0;
  // handle msgs
  for (i=0; i<m; i++) {
    for (j=0; j<n; j++) {
      // msg
      sha256.in[count] <== msg[i][j];
      count += 1;
    }
  }

  // handle public keys
  for (i=0; i<m; i++) {
    for (j=0; j<256; j++) {
      // public keys
      sha256.in[count] <== publicKeys[i][j];
      count += 1;
    }
  }

  // handle S
  for (i=0; i<m; i++) {
    // for (j=0; j<256; j++) {
    for (j=255; j>=0; j--) {
      // S
      sha256.in[count] <== S[i][j];
      count += 1;
    }
  }

  component hashNum0 = ConvertBits2Num(128);
  component hashNum1 = ConvertBits2Num(128);
  for(i=0; i<128; i++) {
    // 1st half of sha256
    hashNum0.in[i] <== sha256.out[i];
    // log("In circom, hashNum0.in[i]:", hashNum0.in[i], "sha256.out[i]:", sha256.out[i]);
    // 2nd half of sha256 
    hashNum1.in[i] <== sha256.out[i + 128];
  }

  log("In circom, hash[0]:", hash[0], ", hashNum0.out:", hashNum0.out);
  log("In circom, hash[1]:", hash[1], ", hashNum1.out:", hashNum1.out);
  // hash[0] is the first half of sha256 as decimal number
  hash[0] === hashNum0.out;
  // hash[1] is the second half of sha256 as decimal number
  hash[1] === hashNum1.out;
}

template ConvertBits2Num(n) {
    signal input in[n];
    signal output out;
    var lc1=0;

    var e2 = 1;
    for (var i = n -1; i >= 0; i--) {
        lc1 += in[i] * e2;
        e2 = e2 + e2;
    }

    lc1 ==> out;
}

// component main {public [hash]} = TestH2PublicKeys(896, 4);