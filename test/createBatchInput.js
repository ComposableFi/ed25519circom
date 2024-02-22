require("circom_tester").wasm;
require("crypto");
const utils = require("./utils");
const { bigInt } = require("fast-check");
const { writeFileSync } = require("fs");

function main() {
  // Note: Please modify your input messages here
  let inputMsgs = [
    "a".repeat(112),
    "a".repeat(110) + "b".repeat(2),
    "a".repeat(108) + "b".repeat(4),
    "a".repeat(106) + "b".repeat(6),
    "a".repeat(106) + "c".repeat(6),
    "a".repeat(106) + "d".repeat(6),
    "a".repeat(106) + "e".repeat(6),
    "a".repeat(106) + "f".repeat(6),
  ];
  for (let i = 0; i < 24; i++) {
    inputMsgs.push("a".repeat(106) + "g".repeat(6));
  }

  const { msgs, sigs, public_keys } = utils.get_input_data_by_msgs(inputMsgs);

  // print public keys
  // for (let i = 0; i < public_keys.length; i++) {
  //   console.log(
  //     `public_keys[${i}]: ${public_keys[i]}}`
  //   );
  // }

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
    sha256Input += hexResult;
  }

  // console.log(`binaryString: ${binaryString}`);
  // console.log(`sha256Input: ${sha256Input}`);

  const sha256ToBitsResult = utils.sha256ToBits(sha256Input);
  let firstPartArray = sha256ToBitsResult.bitsArray.slice(0, 128);
  let secondPartArray = sha256ToBitsResult.bitsArray.slice(128, 256);

  // console.log(`sha256ToBitsResult: ${sha256ToBitsResult.bitsArray}`);

  // the first half of sha256 as decimal number
  let lc1 = utils.bits2Num(firstPartArray);
  // the second half of sha256 as decimal number
  let lc2 = utils.bits2Num(secondPartArray);

  // console.log(`lc1: ${lc1}, lc2: ${lc2}`);

  let inputJson = {
    hash: [lc1, lc2],
    msg: bitsMsg,
    publicKeys: utils.formatPublicKeys(public_keys),
    S: bitsS,
    PointA: PointA,
    PointR: PointR,
  };

  // write batchinput.json to a file
  writeFileSync(`./batchinput.json`, JSON.stringify(inputJson, null, 2));
}

main();
