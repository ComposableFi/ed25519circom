const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const utils = require("./utils");

describe("Test sha256", () => {
  describe("test sha256", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "testSha256.circom")
      );

      let inputJson = {
        sha256In: utils.sha256ToBits("00000001"), // convert to '01'
      };

      const witness = await cir.calculateWitness(inputJson, true);
      // console.log("witness:", witness);

      // assert.ok(witness[3] === 1n);
    });
  });
});
