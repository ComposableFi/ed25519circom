require("./utils");

function getSolidityInput(msgs, public_keys, sigs) {
  let input = "";
  for (let i = 0; i < msgs.length; i++) {
    console.log(`msgs[${i}]: ${msgs[i]}, length: ${msgs.length}`);

    for (let j = 0; j < msgs[i].length; j++) {
      input += msgs[i][j].toString(16).padStart(2, 0);
    }
  }
  for (let i = 0; i < public_keys.length; i++) {
    for (let j = 0; j < public_keys[i].length; j++) {
      input += public_keys[i][j].toString(16).padStart(2, 0);
    }
  }

  // calculate signatures for solidity
  for (let i = 0; i < sigs.length; i++) {
    // get the last 32 bytes of signatures, reverse it
    let certainSig = sigs[i].slice(32).reverse();
    for (let j = 0; j < certainSig.length; j++) {
      // Convert numbers to hexadecimal
      input += certainSig[j].toString(16).padStart(2, 0);
    }
  }

  console.log("Input for solidity:", "0x" + input);
}

// msgs
const msgs = [
  [
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
    97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97, 97,
  ],
];

const publicKeys = [
  [
    55, 251, 221, 66, 69, 135, 110, 28, 123, 33, 56, 165, 173, 117, 87, 254,
    188, 150, 54, 15, 221, 24, 43, 122, 134, 96, 112, 153, 238, 192, 55, 131,
  ],
];

const sigs = [
  [
    191, 74, 248, 136, 176, 50, 2, 197, 218, 151, 27, 142, 254, 55, 171, 45, 70,
    42, 68, 78, 223, 34, 3, 72, 87, 45, 13, 180, 63, 191, 31, 119, 255, 219,
    147, 25, 97, 155, 129, 193, 91, 152, 13, 62, 135, 210, 154, 185, 166, 125,
    118, 143, 124, 112, 127, 89, 47, 240, 100, 238, 119, 203, 141, 7,
  ],
];

// Get input for solidity
getSolidityInput(msgs, publicKeys, sigs);
