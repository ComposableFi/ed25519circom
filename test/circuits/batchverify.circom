pragma circom 2.0.0;

include "../../circuits/batchverify.circom";

component main {public [hash]} = BatchVerify(896, 4);