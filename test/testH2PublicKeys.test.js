const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const crypto = require("crypto");
const utils = require("./utils");
const { bigInt } = require("fast-check");
const { writeFileSync, readFileSync } = require("fs");

describe("Test H2PublicKeys", () => {
  describe("when testing against one test vectors with 16 bits of message", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "testH2PublicKeys.circom")
      );

      // get input data
      // const { msgs, sigs, public_keys } = utils.get_input_data(4);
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
      // for (let i=0; i<24; i++) {
      //   inputMsgs.push("a".repeat(106) + "g".repeat(6));
      // }

      // console.log(`msg length: ${inputMsgs.length}`);

      const fileData = readFileSync(`./data.json`, "utf-8");
      const inputJson2 = JSON.parse(fileData);
      console.log("inputJson2:", inputJson2);

      const msgs = [];
      const sigs = [];
      const public_keys = [];

      for (let i = 0; i < inputJson2.msg.length; i++) {
        msgs.push(Buffer.from(new Uint8Array(inputJson2.msg[0])));
      }
      for (let i = 0; i < inputJson2.sigs.length; i++) {
        sigs.push(new Uint8Array(inputJson2.sigs[0]));
      }
      for (let i = 0; i < inputJson2.pubkeys.length; i++) {
        public_keys.push(new Uint8Array(inputJson2.pubkeys[0]));
      }

      // const msgs = [Buffer.from(new Uint8Array(inputJson2.msg[0]))];
      // let sigs = [new Uint8Array(inputJson2.sigs[0])];
      // let public_keys = [new Uint8Array(inputJson2.pubkeys[0])];


      console.log("msgs1:", msgs);
      console.log("msgs len:", inputJson2.msg[0].length);
      console.log("sigs2:", sigs);
      console.log("public_keys3:", public_keys);

      const msgs_new = []

      for (let i = 0; i < inputJson2.msg.length; i++) {
        let msgs_bits = [];
        msg_msg = inputJson2.msg[i];
        msg_msg.forEach(byte => {
          for (let i = 7; i >= 0; i--) {
              msgs_bits.push((byte >> i) & 1);
          }
        });
        msgs_new.push(msgs_bits);
      }
      


      console.log("msgs_bits len:", msgs_new.length);

      console.log(`msgs: ${msgs_new.length}, sigs: ${sigs[0].length}, public_keys: ${public_keys[0].length}`);


      // get input json
      const { bitsMsg, bitsS, PointA, PointR } = utils.get_input2(
        msgs_new,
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
      writeFileSync(`./circuits/batchverify_cpp/batchinput.json`, JSON.stringify(inputJson, null, 2));
      // writeFileSync(`./circuits/batchverify_js/batchinput.json`, JSON.stringify(inputJson, null, 2));


      // const witness = await cir.calculateWitness(inputJson, true);
      // console.log("witness:", witness);

      // assert.ok(witness[3] === 0n);
    });
  });
});
