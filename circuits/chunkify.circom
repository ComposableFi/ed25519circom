pragma circom 2.0.0;

include "../node_modules/circomlib/circuits/bitify.circom";

// MM for audit:
// Template to divide a given binary number into smaller, fixed-size chunks.
// This template is particularly useful for breaking down large binary numbers into manageable pieces,
// which can then be processed individually in cryptographic computations or other algorithms that require
// input segmentation.
//
// Parameters:
// - n: The total number of bits in the input binary number.
// - chunkSize: The size of each chunk, i.e., how many bits each chunk should contain.
//
// The template ensures that each chunk, except possibly the last one, contains exactly 'chunkSize' bits.
// If the total number of bits 'n' is not a multiple of 'chunkSize', the last chunk will contain the remaining
// bits (less than 'chunkSize').
//
// This template utilizes the 'Bits2Num' component from 'circomlib' to convert each chunk of bits back into a number,
// facilitating further processing or computation on these segmented values.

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

// MM for audit
// Function to calculate the total number of chunks needed to divide the input binary number.
// It rounds up if the total number of bits 'n' is not a multiple of 'chunkSize'.
function calcChunks(n, chunkSize) {
  assert(chunkSize != 0);
  return (n + chunkSize - 1) \ chunkSize;
}
