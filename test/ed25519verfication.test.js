const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const { performance } = require("perf_hooks");
const mlog = require("mocha-logger");
const utils = require("./utils");

describe("ED25519 verifcation test", () => {
  describe("When testing against the RFC test vector", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "verify.circom")
      );
      const pointA = [
        43933056957747458452560886832567536073542840507013052263144963060608791330050n,
        16962727616734173323702303146057009569815335830970791807500022961899349823996n,
        1n,
        47597536765056690778342994103149503974598380825968728087754575050160026478564n,
      ];
      const pointR = [
        26073464383897998325899031212762184271676052677226679463708862316754828477519n,
        20246927599389923510374971105736264637524117420538179767629249587300902801762n,
        1n,
        7867784340861643381702890578607277776011430152424699121581244161773093676488n,
      ];
      const msg = 33455n;
      const S =
        4869643893319708471955165214975585939793846505679808910535986866633137979160n;
      const bufMsg = utils.bigIntToLEBuffer(msg);
      const bufS = utils.bigIntToLEBuffer(S);
      const bitsMsg = utils.buffer2bits(bufMsg);
      const bitsS = utils.pad(utils.buffer2bits(bufS), 255).slice(0, 255);
      const chunkA = [];
      const chunkR = [];

      for (let i = 0; i < 4; i++) {
        chunkA.push(utils.chunkBigInt(pointA[i], BigInt(2 ** 85)));
        chunkR.push(utils.chunkBigInt(pointR[i], BigInt(2 ** 85)));
      }

      for (let i = 0; i < 4; i++) {
        utils.pad(chunkA[i], 3);
        utils.pad(chunkR[i], 3);
      }
      try {
        const startTime = performance.now();
        const inputJson = {
          msg: bitsMsg,
          S: bitsS,
          PointA: chunkA,
          PointR: chunkR,
        };
        const witness = await cir.calculateWitness(inputJson);
        const endTime = performance.now();
        mlog.success(
          `Call to calculate witness took ${endTime - startTime} milliseconds`
        );
        assert.ok(witness[0] === 1n);
        assert.ok(witness[1] === 1n);
      } catch (e) {
        mlog.error(e);
        assert.ok(false);
      }
    });
  });

  describe("When testing against the RFC test vector", () => {
    it("should verify correctly", async () => {
      const cir = await wasmTester(
        path.join(__dirname, "circuits", "verify.circom")
      );
      const pointA = [
        43933056957747458452560886832567536073542840507013052263144963060608791330050n,
        16962727616734173323702303146057009569815335830970791807500022961899349823996n,
        1n,
        47597536765056690778342994103149503974598380825968728087754575050160026478564n,
      ];
      const pointR = [
        26073464383897998325899031212762184271676052677226679463708862316754828477519n,
        20246927599389923510374971105736264637524117420538179767629249587300902801762n,
        1n,
        7867784340861643381702890578607277776011430152424699121581244161773093676488n,
      ];
      const msg = 33456n;
      const S =
        4869643893319708471955165214975585939793846505679808910535986866633137979160n;
      const bufMsg = utils.bigIntToLEBuffer(msg);
      const bufS = utils.bigIntToLEBuffer(S);
      const bitsMsg = utils.buffer2bits(bufMsg);
      const bitsS = utils.pad(utils.buffer2bits(bufS), 255).slice(0, 255);
      const chunkA = [];
      const chunkR = [];

      for (let i = 0; i < 4; i++) {
        chunkA.push(utils.chunkBigInt(pointA[i], BigInt(2 ** 85)));
        chunkR.push(utils.chunkBigInt(pointR[i], BigInt(2 ** 85)));
      }

      for (let i = 0; i < 4; i++) {
        utils.pad(chunkA[i], 3);
        utils.pad(chunkR[i], 3);
      }
      try {
        const witness = await cir.calculateWitness({
          msg: bitsMsg,
          S: bitsS,
          PointA: chunkA,
          PointR: chunkR,
        });
        assert.ok(witness[0] === 1n);
        assert.ok(witness[1] === 0n);
      } catch (e) {
        mlog.error(e);
        assert.ok(false);
      }
    });
  });
});
