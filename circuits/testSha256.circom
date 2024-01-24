pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/sha256/sha256.circom";
include "../node_modules/hash-circuits/circuits/sha2/sha256/sha256_hash_bits.circom";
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

  // 2. by sha256_hash_bits.circom
  log("\nlog in circom by sha256_hash_bits.circom:");
  component sha256_2 = Sha256_hash_bits_digest(8);
  sha256_2.inp_bits[0] <== 0;
  sha256_2.inp_bits[1] <== 0;
  sha256_2.inp_bits[2] <== 0;
  sha256_2.inp_bits[3] <== 0;
  sha256_2.inp_bits[4] <== 0;
  sha256_2.inp_bits[5] <== 0;
  sha256_2.inp_bits[6] <== 0;
  sha256_2.inp_bits[7] <== 1;

  // for (i=0; i<8; i++) {
  //   for (j=0; j<32; j++) {
  //     log(sha256_2.hash_dwords[i][j]);
  //   }
  // }

  for (i=0; i<32; i++) {
    log(sha256_2.hash_bytes[i]);
  }

  // sha256In === sha256.out;
  // for (i=0; i<256; i++) {
  //   sha256In[i] === sha256.out[i];
  // }
}

// component main {public [sha256In]} = TestSha256();
