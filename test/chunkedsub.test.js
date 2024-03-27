const path = require('path');
const assert = require('assert');
const wasmTester = require('circom_tester').wasm;
const { default: fc } = require('fast-check');
const utils = require('./utils');

describe('base 85 subtraction test', () => {
  describe('when performing chunked subtraction on two 200 bits numbers', () => {
    it('should subtract them correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedsub.circom'));
      const a = BigInt(2 ** 200) - BigInt(19);
      const b = BigInt(2 ** 200) - BigInt(27);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.pad(utils.chunkBigInt(a - b), 3);
      assert.ok(witness.slice(1, 3).every((u, i) => u === expected[i]));
      assert.equal(witness[4], 0); // underflow
    });
    it('should underflow correctly', async () => {
      const cir = wasmTester(path.join(__dirname, 'circuits', 'chunkedsub.circom'));
      const a = BigInt(2 ** 200) - BigInt(27);
      const b = BigInt(2 ** 200) - BigInt(19);
      const chunk1 = utils.chunkBigInt(a);
      const chunk2 = utils.chunkBigInt(b);

      const witness = await (await cir).calculateWitness({ a: chunk1, b: chunk2 }, true);
      const expected = utils.pad(utils.chunkBigInt(BigInt(2 ** 200) + a - b), 3);
      assert.ok(witness.slice(1, 3).every((u, i) => u === expected[i]));
      assert.equal(witness[4], 1); // underflow
    });
  });
});
