pragma circom 2.0.0;

include "../../circuits/batchverify.circom";

component main {public [sha256In]} = BatchVerify(16, 8);