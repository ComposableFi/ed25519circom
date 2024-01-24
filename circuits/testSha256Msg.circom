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

   var i;
  var j;

  // 1. by sha256.circom
  component sha256 = Sha256(m * 272);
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

  log("\nlog in circom by sha256.circom:");
   for (i=0; i<256; i++) {
    log(sha256.out[i]);
   }

  for (i=0; i<256; i++) {
    sha256In[i] === sha256.out[i];
  }
}

// component main {public [sha256In]} = TestSha256Msg(16, 4);
