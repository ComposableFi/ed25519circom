const bigintModArith = require("bigint-mod-arith");
const crypto = require("crypto");
const nacl = require("tweetnacl");
const { bigInt } = require("fast-check");

function buffer2bits(buff) {
  const res = [];
  for (let i = 0; i < buff.length; i++) {
    for (let j = 0; j < 8; j++) {
      if ((buff[i] >> j) & 1) {
        res.push(1n);
      } else {
        res.push(0n);
      }
    }
  }
  return res;
}

function convertToEvenLength(hexInput) {
  if (hexInput.length % 2 == 1) {
    return "0" + hexInput;
  }
  return hexInput;
}

function normalize(input) {
  if (IsPowerOfTwo(input.length)) {
    input.push(0n);
  }
  return input;
}

function IsPowerOfTwo(x) {
  return (x & (x - 1)) == 0;
}

function bigIntToLEBuffer(x) {
  return Buffer.from(convertToEvenLength(x.toString(16)), "hex").reverse();
}

function pad(x, n) {
  var total = n - x.length;
  for (var i = 0; i < total; i++) {
    x.push(0n);
  }
  return x;
}
// This function will give the right modulud as expected
function modulus(num, p) {
  return ((num % p) + p) % p;
}

function bitsToBigInt(arr) {
  res = BigInt(0);
  for (var i = 0; i < arr.length; i++) {
    res += BigInt(2) ** BigInt(i) * BigInt(arr[i]);
  }
  return res;
}

// This function will convert a bigInt into the chucks of Integers
function chunkBigInt(n, mod = BigInt(2 ** 51)) {
  if (!n) return [0];
  let arr = [];
  while (n) {
    arr.push(BigInt(modulus(n, mod)));
    n /= mod;
  }
  return arr;
}

// Prime order of Ed25519
let p = BigInt(2 ** 255) - BigInt(19);
let d =
  37095705934669439343138083508754565189542113879843219016388785533085940283555n;
// This function will perform point addition on elliptic curve 25519 to check point addition circom
function point_add(P, Q) {
  let A = modulus((P[1] - P[0]) * (Q[1] - Q[0]), p);
  let B = modulus((P[1] + P[0]) * (Q[1] + Q[0]), p);
  let C = modulus(BigInt(2) * P[3] * Q[3] * d, p);
  let D = modulus(BigInt(2) * P[2] * Q[2], p);

  let E = B - A;
  let F = D - C;
  let G = D + C;
  let H = B + A;

  return [E * F, G * H, F * G, E * H];
}
//This funciton will give the point multiplcation on EC 25519
function point_mul(s, P) {
  let Q = [0n, 1n, 1n, 0n];
  while (s > 0) {
    if (s & 1n) {
      Q = point_add(Q, P);
    }
    P = point_add(P, P);
    s >>= 1n;
  }
  return Q;
}

function dechunk(x, mod = BigInt(2 ** 51)) {
  sum = 0n;
  for (let i = 0; i < x.length; i++) {
    sum += mod ** BigInt(i) * x[i];
  }
  return sum;
}
function point_equal(P, Q) {
  //  x1 / z1 == x2 / z2  <==>  x1 * z2 == x2 * z1
  if (modulus(P[0] * Q[2] - Q[0] * P[2], p) != 0n) {
    return false;
  }
  if (modulus(P[1] * Q[2] - Q[1] * P[2], p) != 0n) {
    return false;
  }
  return true;
}
function point_compress(P) {
  const zinv = bigintModArith.modInv(P[2], p);
  let x = modulus(P[0] * zinv, p);
  let y = modulus(P[1] * zinv, p);
  const inter = y | ((x & 1n) << 255n);
  return buffer2bits(bigIntToLEBuffer(inter));
}

function point_decompress(compressedPoint) {
  const x = compressedPoint; // Assuming compressed point is given as x-coordinate
  const xSquared = modulus(x ** 2n, p);
  const ySquared = modulus((xSquared - 1n) * modInv(121666n, p), p);
  const y = mod_sqrt(ySquared, p);

  return [x, y, 1n];
}

// Modular square root function using Tonelli-Shanks algorithm
function mod_sqrt(a, p) {
  let q = p - 1n;
  let s = 0n;
  while (q % 2n === 0n) {
    q /= 2n;
    s += 1n;
  }

  let n = 2n;
  while (legendreSymbol(n, p) !== p - 1n) {
    n += 1n;
  }

  let z = mod_pow(a, (q + 1n) / 2n, p);
  let c = mod_pow(n, q, p);
  let r = mod_pow(a, (q - 1n) / 2n, p);

  for (let i = 1n; i < s; i++) {
    const prevR = r;
    r = (r * r) % p;

    if (r === 1n && prevR !== 1n && prevR !== p - 1n) {
      return 0n; // No square root exists
    }

    if (c === 1n) {
      z = (z * n) % p;
    }

    c = (c * c) % p;
  }

  return z;
}

// Modular exponentiation function
function mod_pow(base, exponent, modulus) {
  let result = 1n;
  base = base % modulus;

  while (exponent > 0n) {
    if (exponent % 2n === 1n) {
      result = (result * base) % modulus;
    }

    exponent = exponent >> 1n;
    base = (base * base) % modulus;
  }

  return result;
}

// Legendre symbol function
function legendreSymbol(a, p) {
  return mod_pow(a, (p - 1n) / 2n, p);
}

// Modular inverse function
function modInv(a, m) {
  let m0 = m;
  let x0 = 0n;
  let x1 = 1n;

  if (m === 1n) {
    return 0n;
  }

  while (a > 1n) {
    let q = a / m;
    let t = m;

    m = a % m;
    a = t;
    t = x0;

    x0 = x1 - q * x0;
    x1 = t;
  }

  if (x1 < 0n) {
    x1 += m0;
  }

  return x1;
}

// Utility function for modular arithmetic
function modulus(a, p) {
  return ((a % p) + p) % p;
}

function bytesToHex(bytes) {
  return Buffer.from(bytes).toString("hex");
}

// generate input.json
function get_input2(msg, sigs, public_keys) {
  let A = [];
  let R8 = [];
  let S = [];
  let PointA = [];
  let PointR = [];
  let bitsMsgs = [];
  let sha256A = crypto.createHash("sha256");

  for (let i = 0; i < sigs.length; i++) {
    let bitsMsg = msg[i];
    bitsMsgs.push(bitsMsg);
    let sig = sigs[i];
    let pub_key = public_keys[i];
    const pubXCoordinate = BigInt("0x" + bytesToHex(pub_key), 16);
    let pointA = point_decompress(pubXCoordinate);
    const sigXCoordinate = BigInt("0x" + bytesToHex(sig.slice(0, 32)), 16);
    let pointR = point_decompress(sigXCoordinate);

    let chunkA = [];
    let chunkR = [];
    for (let i = 0; i < 4; i++) {
      chunkA.push(chunkBigInt(pointA[i], BigInt(2 ** 85)));
      chunkR.push(chunkBigInt(pointR[i], BigInt(2 ** 85)));
    }
    for (let i = 0; i < 4; i++) {
      pad(chunkA[i], 3);
      pad(chunkR[i], 3);
    }
    sha256A = sha256A.update(pub_key);
    let bitsA = buffer2bits(pub_key);
    let bitsR8 = buffer2bits(sig.slice(0, 32));
    // let bitsS = buffer2bits(sig.slice(32)).slice(0, 255); // original code
    let bitsS = buffer2bits(sig.slice(32));
    A.push(bitsA);
    R8.push(bitsR8);
    S.push(bitsS);
    PointA.push(chunkA);
    PointR.push(chunkR);
  }

  sha256A = sha256A.digest();
  sha256A = [
    BigInt("0x" + sha256A.slice(0, 16).reverse().toString("hex")),
    BigInt("0x" + sha256A.slice(16).reverse().toString("hex")),
  ];
  let input = {
    bitsMsg: bitsMsgs,
    A: A,
    R8: R8,
    bitsS: S,
    PointA: PointA,
    PointR: PointR,
    sha256A,
  };
  return input;
}

// generate input.json
function get_input(msg, sigs, public_keys) {
  let A = [];
  let R8 = [];
  let S = [];
  let PointA = [];
  let PointR = [];
  let bitsMsgs = [];
  let sha256A = crypto.createHash("sha256");

  for (let i = 0; i < sigs.length; i++) {
    let bitsMsg = buffer2bits(msg[i]);
    bitsMsgs.push(bitsMsg);
    let sig = sigs[i];
    let pub_key = public_keys[i];
    const pubXCoordinate = BigInt("0x" + bytesToHex(pub_key), 16);
    let pointA = point_decompress(pubXCoordinate);
    const sigXCoordinate = BigInt("0x" + bytesToHex(sig.slice(0, 32)), 16);
    let pointR = point_decompress(sigXCoordinate);

    let chunkA = [];
    let chunkR = [];
    for (let i = 0; i < 4; i++) {
      chunkA.push(chunkBigInt(pointA[i], BigInt(2 ** 85)));
      chunkR.push(chunkBigInt(pointR[i], BigInt(2 ** 85)));
    }
    for (let i = 0; i < 4; i++) {
      pad(chunkA[i], 3);
      pad(chunkR[i], 3);
    }
    sha256A = sha256A.update(pub_key);
    let bitsA = buffer2bits(pub_key);
    let bitsR8 = buffer2bits(sig.slice(0, 32));
    let bitsS = buffer2bits(sig.slice(32)).slice(0, 255);
    A.push(bitsA);
    R8.push(bitsR8);
    S.push(bitsS);
    PointA.push(chunkA);
    PointR.push(chunkR);
  }
  sha256A = sha256A.digest();
  sha256A = [
    BigInt("0x" + sha256A.slice(0, 16).reverse().toString("hex")),
    BigInt("0x" + sha256A.slice(16).reverse().toString("hex")),
  ];
  let input = {
    bitsMsg: bitsMsgs,
    A: A,
    R8: R8,
    bitsS: S,
    PointA: PointA,
    PointR: PointR,
    sha256A,
  };

  // console.log('input json:', input)
  return input;
}

function get_input_data(n) {
  // const msgs = [];
  // const sigs = [];
  // const public_keys = [];

  

  
  const msgs = [Buffer.from(new Uint8Array([111, 8, 2, 17, 36, 0, 0, 0, 0, 0, 0, 0, 34, 72, 10, 32, 66, 15, 32, 152, 208, 7, 69, 219, 166, 26, 244, 231, 127, 247, 196, 94, 155, 127, 207, 55, 136, 84, 147, 228, 153, 98, 60, 132, 217, 5, 138, 158, 18, 36, 8, 1, 18, 32, 11, 240, 43, 121, 197, 33, 157, 232, 109, 180, 116, 4, 121, 90, 247, 22, 40, 58, 232, 238, 206, 228, 227, 85, 28, 80, 93, 168, 110, 223, 49, 183, 42, 12, 8, 176, 194, 170, 174, 6, 16, 144, 206, 240, 168, 2, 50, 10, 99, 101, 110, 116, 97, 117, 114, 105, 45, 49])).reverse()];
  let sigs = [new Uint8Array([101, 168, 183, 134, 143, 54, 1, 63, 148, 125, 195, 152, 170, 120, 195, 218, 68, 126, 139, 93, 180, 148, 179, 82, 108, 189, 188, 127, 111, 147, 233, 36, 70, 169, 214, 104, 165, 109, 216, 165, 7, 246, 111, 41, 104, 152, 168, 234, 251, 37, 43, 20, 57, 185, 154, 38, 159, 204, 186, 76, 153, 87, 85, 14])];
  let public_keys = [new Uint8Array([16, 147, 45, 80, 193, 165, 204, 196, 89, 59, 167, 137, 249, 34, 61, 211, 57, 184, 100, 157, 6, 199, 160, 237, 149, 254, 14, 202, 131, 61, 183, 163])];

  return {
    msgs,
    sigs,
    public_keys,
  };

  if (n < 1) {
    n = 1;
  }
  for (let i = 1; i <= n; i++) {
    // Generate a key pair
    const keyPair = nacl.sign.keyPair();
    public_keys.push(keyPair.publicKey);

    let msg = BigInt(i + 10000);
    msg = bigIntToLEBuffer(msg);
    msgs.push(msg);

    // Sign the data with the private key
    const signature = nacl.sign.detached(msg, keyPair.secretKey);
    sigs.push(signature);
  }

  return {
    msgs,
    sigs,
    public_keys,
  };
}

function get_input_data_by_msgs(inputs) {
  const msgs = [];
  const sigs = [];
  const public_keys = [];
  const n = inputs.length;
  if (n < 1) {
    n = 1;
  }
  for (let i = 0; i < n; i++) {
    // Generate a key pair
    const keyPair = nacl.sign.keyPair();
    public_keys.push(keyPair.publicKey);

    let msg = binaryStringToArray(text2Binary(inputs[i].toString()));
    msgs.push(msg);

    // Sign the data with the private key
    const signature = nacl.sign.detached(
      new Uint8Array(msg),
      keyPair.secretKey
    );
    sigs.push(signature);
  }

  return {
    msgs,
    sigs,
    public_keys,
  };
}

function get_static_input_data() {
  const msgs = [];
  const sigs = [];
  const public_keys = [];
  // Create some data to sign
  let data1 = BigInt(10001);
  data1 = bigIntToLEBuffer(data1);

  let data2 = BigInt(33455);
  data2 = bigIntToLEBuffer(data2);

  let publicKey1 = new Uint8Array([
    88, 107, 12, 98, 40, 135, 65, 81, 201, 254, 219, 128, 23, 203, 12, 150, 114,
    254, 47, 199, 155, 140, 142, 105, 113, 3, 169, 77, 107, 195, 141, 212,
  ]);

  let publicKey2 = new Uint8Array([
    5, 175, 189, 71, 92, 118, 182, 4, 154, 50, 116, 85, 240, 12, 229, 122, 99,
    21, 41, 8, 205, 202, 60, 254, 37, 199, 124, 133, 234, 67, 152, 54,
  ]);

  // let publicKey = keyPair.publicKey
  let signature1 = new Uint8Array([
    27, 88, 152, 79, 174, 103, 98, 23, 66, 229, 179, 250, 45, 208, 240, 183, 12,
    34, 164, 152, 155, 148, 140, 149, 95, 202, 230, 241, 228, 43, 47, 188, 253,
    45, 16, 1, 90, 223, 123, 21, 6, 244, 246, 24, 244, 196, 153, 154, 188, 141,
    116, 67, 22, 231, 34, 172, 30, 250, 121, 202, 210, 110, 239, 7,
  ]);

  let signature2 = new Uint8Array([
    36, 235, 41, 245, 213, 147, 226, 57, 134, 241, 34, 185, 120, 212, 166, 242,
    37, 17, 207, 192, 48, 147, 126, 246, 242, 138, 98, 122, 122, 165, 192, 3,
    91, 88, 246, 57, 52, 27, 181, 141, 163, 234, 7, 74, 106, 243, 55, 151, 30,
    43, 136, 27, 18, 246, 200, 232, 219, 87, 83, 158, 20, 154, 136, 10,
  ]);
  msgs.push(data1);
  sigs.push(signature1);
  public_keys.push(publicKey1);
  msgs.push(data2);
  sigs.push(signature2);
  public_keys.push(publicKey2);

  return {
    msgs,
    sigs,
    public_keys,
  };
}

function getBinaryString(bitsMsg, bitsS, PointA, PointR) {
  let s = "";
  for (i = 0; i < bitsMsg.length; i++) {
    // console.log('bitsMsg[i]:', bitsMsg[i], 'bitsMsg[i] len:', bitsMsg[i].length)
    for (j = 0; j < bitsMsg[i].length; j++) {
      // console.log("bitsMsg j:", bitsMsg[i][j])
      s += bitsMsg[i][j].toString();
    }
  }

  for (i = 0; i < bitsS.length; i++) {
    // console.log('bitsS[i]:', bitsS[i], 'bitsS[i] len:', bitsS[i].length)
    // add addition bit
    s += "0";
    for (j = 0; j < bitsS[i].length; j++) {
      // console.log("bitsS j:", bitsS[i][j])
      s += bitsS[i][j].toString();
    }
  }

  let totalLen = 88;

  for (i = 0; i < PointA.length; i++) {
    // console.log("PointA i:", PointA[i])
    for (j = 0; j < PointA[i].length; j++) {
      // console.log("PointA j:", PointA[i][j])
      for (k = 0; k < PointA[i][j].length; k++) {
        let pointVal = PointA[i][j][k];
        if (pointVal == 0) {
          s += pointVal.toString().padStart(totalLen, 0);
        } else if (pointVal == 1) {
          s += pointVal.toString().padStart(totalLen, 0);
        } else {
          let pointValBinary = pointVal.toString(16);
          pointValBinary = hexToBinary(pointValBinary);
          // console.log('1111 PointA[i][j][k]:', PointA[i][j][k], 'pointValBinary:', pointValBinary)
          pointValBinary = pointValBinary.padStart(totalLen, 0);

          s += pointValBinary;
        }
      }
    }
  }

  for (i = 0; i < PointR.length; i++) {
    // console.log("PointR i:", PointR[i])
    for (j = 0; j < PointR[i].length; j++) {
      // console.log("PointR j:", PointR[i][j])
      for (k = 0; k < PointR[i][j].length; k++) {
        let pointVal = PointR[i][j][k];
        if (pointVal == 0) {
          s += pointVal.toString().padStart(totalLen, 0);
        } else if (pointVal == 1) {
          s += pointVal.toString().padStart(totalLen, 0);
        } else {
          let pointValBinary = pointVal.toString(16);
          pointValBinary = hexToBinary(pointValBinary);
          // console.log('1111 PointR[i][j][k]:', PointR[i][j][k], 'pointValBinary:', pointValBinary)
          pointValBinary = pointValBinary.padStart(totalLen, 0);

          s += pointValBinary;
        }
      }
    }
  }

  // console.log("s3:", s);
  return s;
}

function getBinaryOfMsgSAndPublicKeys(bitsMsg, bitsS, publicKeys) {
  let s = "";
  for (i = 0; i < bitsMsg.length; i++) {
    // console.log('bitsMsg[i]:', bitsMsg[i], 'bitsMsg[i] len:', bitsMsg[i].length)
    for (j = 0; j < bitsMsg[i].length; j++) {
      // console.log("bitsMsg j:", bitsMsg[i][j])
      s += bitsMsg[i][j].toString();
    }
  }

  for (i = 0; i < publicKeys.length; i++) {
    // console.log(`getBinaryOfMsgSAndPublicKeys publicKeys[${i}]: ${publicKeys[i]}, public keys length: ${publicKeys[i].length}`);
    // for (j = 0; j < publicKeys[i].length; j++) {
    for (j = 0; j < publicKeys[i].length; j++) {
      // console.log(`publicKeys[${i}][${j}]: ${publicKeys[i][j]}, binary: ${num2Binary(publicKeys[i][j])}`);
      s += num2Binary(publicKeys[i][j]);
    }
  }

  for (i = 0; i < bitsS.length; i++) {
    // console.log('bitsS[i]:', bitsS[i], 'bitsS[i] len:', bitsS[i].length)
    // // add addition bit
    // s += "0";
    // for (j = 0; j < bitsS[i].length; j++) {
    // reverse the bits
    for (j = bitsS[i].length - 1; j >= 0; j--) {
      // console.log("bitsS j:", bitsS[i][j])
      s += bitsS[i][j].toString();
    }
  }

  // console.log("s3:", s);
  return s;
}

// 00000001
// => 01
// input: a1
function sha256ToBits(input) {
  // inputHex = input.toHex();
  // let hash = crypto.createHash("sha256").update(inputHex, "hex").digest("hex");
  let hash = crypto.createHash("sha256").update(input, "hex").digest("hex");
  console.log(`hash: ${hash}`);

  const binaryString = hexToBinary(hash);
  // console.log(`sha256ToBits: ${binaryString}`);

  const bitsArray = binaryStringToArray(binaryString);
  // console.log(`bitsArray: ${bitsArray}`);

  return {
    bitsArray: bitsArray,
  };
}

function binaryStringToArray(binaryString) {
  const bitsArary = [];
  for (let i = 0; i < binaryString.length; i++) {
    bitsArary.push(binaryString[i]);
  }
  return bitsArary;
}

function hexToBinary(hexString) {
  return hexString
    .split("")
    .map((hex) => parseInt(hex, 16).toString(2).padStart(4, "0"))
    .join("");
}

function binaryToHex(binaryString) {
  return parseInt(binaryString, 2).toString(16);
}

function binaryToHexWithPadStart(binaryString) {
  return parseInt(binaryString, 2).toString(16).padStart(2, "0");
}

function bits2NumInCircom(bitsArary) {
  let lc1 = BigInt("0");
  let e2 = BigInt("1");
  let len = bitsArary.length;
  for (let i = 0; i < len; i++) {
    lc1 += BigInt(bitsArary[i]) * BigInt(e2);
    e2 = BigInt(e2) + BigInt(e2);
  }
  return lc1;
}

function bits2Num(_bitsArray) {
  let lc1 = BigInt("0");
  let e2 = BigInt("1");
  const len = _bitsArray.length;
  for (let i = len - 1; i >= 0; i--) {
    lc1 += BigInt(_bitsArray[i]) * BigInt(e2);
    e2 = BigInt(e2) + BigInt(e2);
  }
  return lc1;
}

function text2Binary(input) {
  let binaryResult = "";
  for (let char of input) {
    if (isNaN(Number(char, 10))) {
      binaryResult += char.charCodeAt().toString(2).padStart(8, 0);
    } else {
      binaryResult += parseInt(char).toString(2).padStart(8, 0);
    }
  }
  return binaryResult;
}

function num2Binary(num) {
  return parseInt(num).toString(2).padStart(8, 0);
}

function formatPublicKeys(publicKeys) {
  let formattedPublicKeys = [];
  for (let i = 0; i < publicKeys.length; i++) {
    let formattedPublicKey = [];
    for (let j = 0; j < publicKeys[i].length; j++) {
      let item = binaryStringToArray(num2Binary(publicKeys[i][j]));
      for (let k = 0; k < item.length; k++) {
        formattedPublicKey.push(item[k]);
      }
    }
    formattedPublicKeys.push(formattedPublicKey);
  }
  return formattedPublicKeys;
}

// num array to binary string
function numArrayToBinaryString(numArray) {
  let binaryString = "";
  for (let i = 0; i < numArray.length; i++) {
    binaryString += numArray[i];
  }
  return binaryString;
}

module.exports = {
  buffer2bits,
  convertToEvenLength,
  normalize,
  bigIntToLEBuffer,
  pad,
  chunkBigInt,
  bitsToBigInt,
  point_add,
  modulus,
  point_mul,
  dechunk,
  point_equal,
  point_compress,
  point_decompress,
  bytesToHex,
  get_input_data,
  get_static_input_data,
  get_input,
  getBinaryString,
  sha256ToBits,
  binaryToHex,
  hexToBinary,
  binaryStringToArray,
  bits2NumInCircom,
  text2Binary,
  get_input_data_by_msgs,
  get_input2,
  num2Binary,
  getBinaryOfMsgSAndPublicKeys,
  formatPublicKeys,
  bits2Num,
  numArrayToBinaryString,
  binaryToHexWithPadStart,
};
