pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/circomlib/circuits/bitify.circom";

template TestSha256() {
  signal input sha256In[256];
  signal input msg[8];

   var i;
   var j;

  // 1. by sha256.circom
  component sha256_1 = Sha256(8);
  // sha256_1.in[0] <== 0;
  // sha256_1.in[1] <== 0;
  // sha256_1.in[2] <== 0;
  // sha256_1.in[3] <== 0;
  // sha256_1.in[4] <== 0;
  // sha256_1.in[5] <== 0;
  // sha256_1.in[6] <== 0;
  // sha256_1.in[7] <== 1;
  for (i=0; i<8; i++) {
    sha256_1.in[i] <== msg[i];
  }


  // var i;

  log("\nlog in circom by sha256.circom:");
   for (i=0; i<256; i++) {
    log(sha256_1.out[i]);
   }

   for (i=0; i<256; i++) {
    sha256In[i] === sha256_1.out[i];
  }
}

// component main {public [sha256In]} = TestSha256();
