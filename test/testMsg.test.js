const utils = require("./utils");

function main() {
  // get input data
  const { msgs, sigs, public_keys } = utils.get_input_data(8);

  // get input json
  const { bitsMsg, bitsS, PointA, PointR } = utils.get_input(
    msgs,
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

  let binaryString = utils.getBinaryString(
    bitsMsg,
    bitsS,
    PointA,
    PointR
  );

  // console.log(`binaryString: ${binaryString}`);

  let sha256Input = "";
  for (let i = 0; i < binaryString.length; i += 4) {
    const temp = binaryString.slice(i, i + 4);
    // console.log(`temp: ${temp}`)
    const hexResult = utils.binaryToHex(temp);
    sha256Input += hexResult;
  }

  let inputJson = {
    sha256In: utils.sha256ToBits(sha256Input).bitsArray,
    msg: utils.binaryStringToArray(binaryString),
  };

  // console.log(`inputJson: ${JSON.stringify(inputJson)}`);
}

main();
