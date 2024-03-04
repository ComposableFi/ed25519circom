const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const crypto = require("crypto");
const utils = require("./utils");
const { bigInt } = require("fast-check");
const { writeFileSync } = require("fs");

describe("Test H2PublicKeys", () => {
  describe("when testing against one test vectors with 16 bits of message", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "testH2PublicKeys.circom")
      );

      // get input data
      // const { msgs, sigs, public_keys } = utils.get_input_data(4);
      let inputMsgs = [
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        "a".repeat(118),
        // "a".repeat(110) + "b".repeat(2),
        // "a".repeat(108) + "b".repeat(4),
        // "a".repeat(106) + "b".repeat(6),
        // "a".repeat(106) + "c".repeat(6),
        // "a".repeat(106) + "d".repeat(6),
        // "a".repeat(106) + "e".repeat(6),
        // "a".repeat(106) + "f".repeat(6),
      ];
      // for (let i=0; i<24; i++) {
      //   inputMsgs.push("a".repeat(106) + "g".repeat(6));
      // }

      // console.log(`msg length: ${inputMsgs.length}`);

      const { msgs, sigs, public_keys } =
        utils.get_input_data_by_msgs(inputMsgs);

      // get input json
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
        // console.log(`temp: ${temp}`)
        const hexResult = utils.binaryToHex(temp);
        sha256Input += hexResult;
      }
      const sha256ToBitsResult = utils.sha256ToBits(sha256Input);
      let firstPartArray = sha256ToBitsResult.bitsArray.slice(0, 128);
      let secondPartArray = sha256ToBitsResult.bitsArray.slice(128, 256);

      // console.log(`firstPartArray: ${firstPartArray}`);
      // console.log(`secondPartArray: ${secondPartArray}`);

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
      writeFileSync(`./batchinput12_val_118_len.json`, JSON.stringify(inputJson, null, 2));

      // const witness = await cir.calculateWitness(inputJson, true);
      // console.log("witness:", witness);

      // assert.ok(witness[3] === 0n);
    });
  });
});
