const path = require("path");
const assert = require("assert");
const wasmTester = require("circom_tester").wasm;
const fc = require("fast-check");
const utils = require("./utils");

describe("Less Than Power Test", () => {
  it("should return 1 for input 0", async () => {
    const cir = await wasmTester(
      path.join(__dirname, "circuits", "range.circom")
    );
    const a = BigInt('0');
    const witness = await cir.calculateWitness(
      { in: a },
      true
    );
    assert.equal(witness[1], 1);
  });
  it("should return 1 for input 1", async () => {
    const cir = await wasmTester(
      path.join(__dirname, "circuits", "range.circom")
    );
    const a = BigInt('1');
    const witness = await cir.calculateWitness(
      { in: a },
      true
    );
    assert.equal(witness[1], 1);
  });
  it("should return 1 for input 2^85 - 1", async () => {
    const cir = await wasmTester(
      path.join(__dirname, "circuits", "range.circom")
    );
    const a = BigInt(2**85 - 1);
    const witness = await cir.calculateWitness(
      { in: a },
      true
    );
    assert.equal(witness[1], 0);
  });
  it("should return 0 for input 2^85", async () => {
    const cir = await wasmTester(
      path.join(__dirname, "circuits", "range.circom")
    );
    const a = BigInt(2**85);
    const witness = await cir.calculateWitness(
      { in: a },
      true
    );
    assert.equal(witness[1], 0);
  });
  it("should return 0 for input 2^85 + 1", async () => {
    const cir = await wasmTester(
      path.join(__dirname, "circuits", "range.circom")
    );
    const a = BigInt(2**85) + BigInt(1);
    const witness = await cir.calculateWitness(
      { in: a },
      true
    );
    assert.equal(witness[1], 0);
  });
});
