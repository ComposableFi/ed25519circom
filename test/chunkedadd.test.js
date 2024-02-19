const path = require('path');
const assert = require('assert');
const wasmTester = require('circom_tester').wasm;
const { default: fc } = require('fast-check');
const utils = require('./utils');

describe('base 85 addition test', () => {
  describe('when performing chunked addition on two 200 bits numbers', () => {
    it('should add them correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedadd.circom'));
      const a = BigInt(2 ** 200) - BigInt(19);
      const b = BigInt(2 ** 200) - BigInt(27);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.chunkBigInt(a + b);
      assert.ok(witness.slice(1, 4).every((u, i) => u === expected[i]));
    });
    it('should carry correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedadd.circom'));
      const a = BigInt(2 ** 255) - BigInt(1);
      const b = BigInt(2 ** 255) - BigInt(1);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.chunkBigInt(a + b);
      assert.ok(witness.slice(1, 4).every((u, i) => u === expected[i]));
    });
  });
  describe('when performing chunked addition on two randomly generated 200 bits numbers', () => {
    it('should add them correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedadd1.circom'));
      await fc.assert(
        fc.asyncProperty(
          fc.bigInt(2n, BigInt(2 ** 200) - 19n),
          fc.bigInt(2n, BigInt(2 ** 200) - 27n),
          async (a, b, c, d) => {
            const chunk1 = utils.pad(utils.chunkBigInt(a), 4);
            const chunk2 = utils.pad(utils.chunkBigInt(b), 4);

            const witness = await (await cir).calculateWitness(
              { a: chunk1, b: chunk2 },
              true,
            );
            const expected = utils.pad(utils.chunkBigInt(a + b), 5);
            return witness.slice(1, 6).every((u, i) => u === expected[i]);
          },
        ),
      );
    });
  });
  describe('when performing chunked irregular addition on 700 and 500 bits numbers', () => {
    it('should add them correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedaddirregular.circom'));
      const a = BigInt(2 ** 700) - BigInt(19);
      const b = BigInt(2 ** 500) - BigInt(27);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.chunkBigInt(a + b);
      assert.ok(witness.slice(1, 10).every((u, i) => u === expected[i]));
    });
    it('should carry correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedaddirregular.circom'));
      const a = BigInt(2 ** 765) - BigInt(1);
      const b = BigInt(2 ** 510) - BigInt(1);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.chunkBigInt(a + b);
      assert.ok(witness.slice(1, 11).every((u, i) => u === expected[i]));
    });
  });
});
