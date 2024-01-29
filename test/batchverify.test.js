const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const crypto = require("crypto");
const utils = require("./utils");
const { bigInt } = require("fast-check");
const { writeFileSync } = require("fs");

describe("Batch Verification test", () => {
  describe("when testing against one test vectors with 16 bits of message", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "batchverify.circom")
      );

      // get input data
      const { msgs, sigs, public_keys } = utils.get_input_data(4);

      // get input json
      const { bitsMsg, bitsS, PointA, PointR } = utils.get_input(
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

      // let binaryString = utils.getBinaryString(bitsMsg, bitsS, PointA, PointR);

      // let sha256Input = "";
      // for (let i = 0; i < binaryString.length; i += 4) {
      //   const temp = binaryString.slice(i, i + 4);
      //   // console.log(`temp: ${temp}`)
      //   const hexResult = utils.binaryToHex(temp);
      //   sha256Input += hexResult;
      // }

      let inputJson = {
        // sha256In: utils.sha256ToBits(sha256Input).bitsArray,
        msg: bitsMsg,
        S: bitsS,
        PointA: PointA,
        PointR: PointR,
      };

      // write batchinput.json to a file
      writeFileSync(`./batchinput.json`, JSON.stringify(inputJson, null, 2));

      const witness = await cir.calculateWitness(inputJson, true);
      // console.log("witness:", witness);

      assert.ok(witness[3] === 0n);
    });
  });
});
