require("circom_tester").wasm;
require("crypto");
const utils = require("./utils");
const { bigInt } = require("fast-check");
const { writeFileSync } = require("fs");

function main() {
  // Note: Please modify your input messages here
  let inputMsgs = [
    "a".repeat(112),
    // "a".repeat(110) + "b".repeat(2),
    // "a".repeat(108) + "b".repeat(4),
    // "a".repeat(106) + "b".repeat(6),
    // "a".repeat(106) + "c".repeat(6),
    // "a".repeat(106) + "d".repeat(6),
    // "a".repeat(106) + "e".repeat(6),
    // "a".repeat(106) + "f".repeat(6),
  ];
  // for (let i = 0; i < 24; i++) {
  //   inputMsgs.push("a".repeat(106) + "g".repeat(6));
  // }

  const { msgs, sigs, public_keys } = utils.get_input_data_by_msgs(inputMsgs);

  // print messages
  let msgs112s = [];
  for (let i = 0; i < msgs.length; i++) {
    // console.log(`msgs[${i}]: ${msgs[i]}`);

    let msgs112 = [];
    for (let j = 0; j < msgs[i].length; j += 8) {
      const temp = msgs[i].slice(j, j + 8);
      const tempNum = utils.bits2Num(temp);
      msgs112.push("0x" + tempNum.toString(16).padStart(2, 0));
    }

    msgs112s.push(msgs112);
  }
  console.log("msgs112s:", JSON.stringify(msgs112s));

  // print public keys
  let publicKeys = [];
  for (let i = 0; i < public_keys.length; i++) {
    // console.log(`public_keys[${i}]: ${public_keys[i]}`);
    let publicKey = [];
    for (let j = 0; j < public_keys[i].length; j++) {
      publicKey.push("0x" + public_keys[i][j].toString(16).padStart(2, 0));
    }
    publicKeys.push(publicKey);
  }
  console.log("publicKeys:", JSON.stringify(publicKeys));

  // print signatures
  let signatures = [];
  for (let i = 0; i < sigs.length; i++) {
    // console.log(`sigs[${i}]: ${sigs[i]}`);
    let signature = [];
    for (let j = 0; j < sigs[i].length; j++) {
      signature.push(sigs[i][j].toString(16).padStart(2, 0));
    }
    signatures.push(sigs[i].toString().split(","));
  }
  console.log("signatures:", JSON.stringify(signatures));

  // calculate signatures for solidity
  let sigsForSolidity = [];
  for (let i = 0; i < sigs.length; i++) {
    // get the last 32 bytes of sigs, reverse it
    let certainSig = sigs[i].slice(32).reverse();
    // console.log(`certainSig[${i}]: ${certainSig}`);
    let sigForSolidity = [];
    for (let j = 0; j < certainSig.length; j++) {
      // Convert numbers to hexadecimal
      sigForSolidity.push("0x" + certainSig[j].toString(16).padStart(2, 0));
    }
    sigsForSolidity.push(sigForSolidity);
  }
  console.log("Sigs for Solidity:", JSON.stringify(sigsForSolidity));

  concatMsgPublicKeyAndS(msgs, public_keys, sigs);

  const { bitsMsg, bitsS, PointA, PointR } = utils.get_input2(
    msgs,
    sigs,
    public_keys
  );

  for (let i in PointA) {
    if (PointA[i].length == 4) {
      for (let j in PointA[i]) {
        if (PointA[i][j].length == 4) {
          PointA[i][j] = PointA[i][j].slice(0, 3);
        }
      }
    }
  }

  for (let i in PointR) {
    if (PointR[i].length == 4) {
      for (let j in PointR[i]) {
        if (PointR[i][j].length == 4) {
          PointR[i][j] = PointR[i][j].slice(0, 3);
        }
      }
    }
  }

  let binaryString = utils.getBinaryOfMsgSAndPublicKeys(
    bitsMsg,
    bitsS,
    public_keys
  );
  let sha256Input = "";
  for (let i = 0; i < binaryString.length; i += 4) {
    const temp = binaryString.slice(i, i + 4);
    const hexResult = utils.binaryToHex(temp);
    // console.log(`temp: ${temp}, hexResult: ${hexResult}`);
    sha256Input += hexResult;
  }

  console.log(`sha256Input: ${sha256Input}`);

  const sha256ToBitsResult = utils.sha256ToBits(sha256Input);
  let firstPartArray = sha256ToBitsResult.bitsArray.slice(0, 128);
  let secondPartArray = sha256ToBitsResult.bitsArray.slice(128, 256);

  // the first half of sha256 as decimal number
  let hash1 = utils.bits2Num(firstPartArray);
  // the second half of sha256 as decimal number
  let hash2 = utils.bits2Num(secondPartArray);

  console.log(`hash1: ${hash1}, hash2: ${hash2}`);

  let inputJson = {
    hash: [hash1, hash2],
    msg: bitsMsg,
    publicKeys: utils.formatPublicKeys(public_keys),
    S: bitsS,
    PointA: PointA,
    PointR: PointR,
  };

  // write batchinput.json to a file
  writeFileSync(`./batchinput.json`, JSON.stringify(inputJson, null, 2));

  console.log("batchinput.json has been written to the current directory");
}

function concatMsgPublicKeyAndS(msgs, public_keys, sigs) {
  let input = "";
  for (let i = 0; i < msgs.length; i++) {
    // console.log(`msgs[${i}]: ${msgs[i]}`);

    for (let j = 0; j < msgs[i].length; j += 8) {
      const temp = msgs[i].slice(j, j + 8);
      const tempNum = utils.bits2Num(temp);
      input += tempNum.toString(16).padStart(2, 0);
    }
  }
  for (let i = 0; i < public_keys.length; i++) {
    for (let j = 0; j < public_keys[i].length; j++) {
      input += public_keys[i][j].toString(16).padStart(2, 0);
    }
  }

  // calculate signatures for solidity
  for (let i = 0; i < sigs.length; i++) {
    // get the last 32 bytes of sigs, reverse it
    let certainSig = sigs[i].slice(32).reverse();
    for (let j = 0; j < certainSig.length; j++) {
      // Convert numbers to hexadecimal
      input += certainSig[j].toString(16).padStart(2, 0);
    }
  }

  console.log("Input in total for solidity:", "0x" + input);
}

main();
