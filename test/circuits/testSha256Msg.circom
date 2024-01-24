pragma circom 2.0.0;

include "../../circuits/testSha256Msg.circom";

component main {public [sha256In]} = TestSha256Msg(16, 4);