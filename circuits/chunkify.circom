pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";

template Chunkify(n, chunkSize) {
  // Ensure chunkSize and n are greater than 0
  assert(n > 0);
  assert(chunkSize > 0);
  // Define the input signal containing 'n' bits
  signal input in[n];
  // Calculate the number of chunks needed
  var numChunks = calcChunks(n, chunkSize);
  // Define the output signal, which will contain 'numChunks' chunks
  signal output out[numChunks];

  // Define an array of bit converters for each chunk
  component bitifer[numChunks];

  // Initialize variables
  var remaining = n;
  var i;
  var offset;
  var numBitsToConvert;

  // Loop through each chunk
  for (var chunkIndex=0; chunkIndex<numChunks; chunkIndex++) {
    // Determine the number of bits to convert in this chunk
    if (remaining < chunkSize) {
      numBitsToConvert = remaining;
    } else {
      numBitsToConvert = chunkSize;
    }

    // Create a bit converter for this chunk
    bitifer[chunkIndex] = Bits2Num(numBitsToConvert);
    // Calculate the offset for this chunk
    offset = chunkSize * chunkIndex;

    // Connect input bits to the bit converter
    for (i=0; i<numBitsToConvert; i++) {
      bitifer[chunkIndex].in[i] <== in[offset+i];
    }
    // Connect the output of the bit converter to the corresponding chunk in the output
    out[chunkIndex] <== bitifer[chunkIndex].out;
    // Update the remaining bits
    remaining -= chunkSize;
  }
}

function calcChunks(n, chunkSize) {
  assert(chunkSize != 0);
  return (n + chunkSize - 1) \ chunkSize;
}
