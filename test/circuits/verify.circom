pragma circom 2.0.0;

include "../../circuits/verify.circom";

component main {public [msg, S]} = Ed25519Verifier(16);