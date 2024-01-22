pragma circom 2.0.0;

include "../../circuits/testSha256.circom";

component main {public [sha256In]} = TestSha256();
