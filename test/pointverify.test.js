const path = require('path');
const assert = require('assert');
const wasmTester = require('circom_tester').wasm;
const { default: fc } = require('fast-check');
const utils = require('./utils');

describe('Point Verify test on ed25519', () => {
  it('should verify P correctly', async () => {
    const cir = await wasmTester(path.join(__dirname, 'circuits', 'point-verify.circom'));
    const P = [
      15112221349535400772501151409588531511454012693041857206046113283949847762202n,
      46316835694926478169428394003475163141307993866256225615783033603165251855960n,
      1n,
      46827403850823179245072216630277197565144205554125654976674165829533817101731n,
    ];

    const chunk = [];
    for (let i = 0; i < 4; i++) {
      chunk.push(utils.chunkBigInt(P[i], BigInt(2 ** 85)));
      utils.pad(chunk[i], 3);
    }

    const witness = await cir.calculateWitness({ P: chunk }, true);
  });
});
