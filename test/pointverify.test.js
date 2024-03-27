const path = require('path');
const assert = require('assert');
const wasmTester = require('circom_tester').wasm;
const { default: fc } = require('fast-check');
const utils = require('./utils');

describe('Point Verify test on ed25519', () => {
  it('should verify P correctly', async () => {
    const cir = await wasmTester(path.join(__dirname, 'circuits', 'point-verify.circom'));
    const P = [
      43933056957747458452560886832567536073542840507013052263144963060608791330050n,
      16962727616734173323702303146057009569815335830970791807500022961899349823996n,
      1n,
      47597536765056690778342994103149503974598380825968728087754575050160026478564n,
    ];

    const chunk = [];
    for (let i = 0; i < 4; i++) {
      chunk.push(utils.chunkBigInt(P[i], BigInt(2 ** 85)));
      utils.pad(chunk[i], 3);
    }

    const witness = await cir.calculateWitness({ P: chunk }, true);
  });
});
