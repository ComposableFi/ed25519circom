pragma circom 2.0.0;

include "./chunkify.circom";
include "./binadd.circom";
include "./range.circom";

// Define a template for fast binary multiplication
template BinMulFast(m, n) {

  // Define the constants for the chunks over 255 bits number
  // We produce chunks of 51x5, and the product, as in regular bit multiplication, is two
  // times the bit length.
  var CHUNK_SIZE = 51;
  var PRODUCT_BITS = 102;

  // Input signals for two binary numbers to be multiplied
  signal input in1[m]; // Binary input number 1 with 'm' bits
  signal input in2[n]; // Binary input number 2 with 'n' bits
  // Output signal for the binary product
  signal output out[m+n]; // Binary output product with 'm + n' bits

  // Declare variables and components for chunking and processing
  var i;
  var j;

  // Component for chunkifying the first input
  component chunkify1 = Chunkify(m, CHUNK_SIZE);
  // Calculate the number of 51-bit chunks needed for input 1
  var numChunks1 = calcChunks(m, CHUNK_SIZE);

  // Connect each bit of input 1 to the chunkify component
  for (i=0; i<m; i++) {
    chunkify1.in[i] <== in1[i];
  }

  // Component for chunkifying the second input
  component chunkify2 = Chunkify(n, CHUNK_SIZE);
  // Calculate the number of 51-bit chunks needed for input 2
  var numChunks2 = calcChunks(n, CHUNK_SIZE);

  // Connect each bit of input 2 to the chunkify component
  for (i=0; i<n; i++) {
    chunkify2.in[i] <== in2[i];
  }

  component bitifiers[numChunks1*numChunks2];
  var bitifiedProduct[numChunks1*numChunks2][m+n];
  var k;
  var endOfBits;
  component adders[numChunks1*numChunks2-1];
  for (i=0; i<numChunks1; i++) {
    for (j=0; j<numChunks2; j++) {
      bitifiers[i*numChunks2 + j] = Num2Bits(PRODUCT_BITS);
      bitifiers[i*numChunks2 + j].in <== chunkify1.out[i] * chunkify2.out[j];

      if ((i+j)*CHUNK_SIZE+PRODUCT_BITS < m+n) {
        endOfBits = (i+j)*CHUNK_SIZE+PRODUCT_BITS;
      } else {
        endOfBits = m+n;
      }
      for (k = 0; k < m+n; k++) {
        if (k >= (i+j)*CHUNK_SIZE && k < endOfBits) {
          bitifiedProduct[i*numChunks2 + j][k] = bitifiers[i*numChunks2 + j].out[k-(i+j)*CHUNK_SIZE];
        } else {
          bitifiedProduct[i*numChunks2 + j][k] = 0;
        }
      }

      if (i!=0 || j!=0) {
        if ((numChunks2 > 1 && i==0 && j==1) || (numChunks2 ==1 && i==1 && j==0)) {
          adders[0] = BinAdd(m+n);
        } else {
          adders[i*numChunks2 + j-1] = BinAdd(m+n);
        }
        for (k=0; k<m+n; k++) {
          if ((numChunks2 > 1 && i==0 && j==1) || (numChunks2 ==1 && i==1 && j==0)) {
            adders[0].in[0][k] <== bitifiedProduct[0][k];
            adders[0].in[1][k] <== bitifiedProduct[1][k];
          } else {
            adders[i*numChunks2 + j-1].in[0][k] <== adders[i*numChunks2 + j-2].out[k];
            adders[i*numChunks2 + j-1].in[1][k] <== bitifiedProduct[i*numChunks2 + j][k];
          }
        }
      }
    }
  }

  if (numChunks1*numChunks2 == 1) {
    for (i=0; i<m+n; i++) {
      out[i] <== bitifiedProduct[0][i];
    }
  } else {
      for (i=0; i<m+n; i++) {
        out[i] <== adders[numChunks1*numChunks2-2].out[i];
      }
  }
}

// Define a template for chunked binary multiplication
// m: chunks count for `in1`
// n: chunks count for `in2`
template ChunkedMul(m, n, base){
  // Input signals for two binary numbers to be multiplied
  signal input in1[m]; // Binary input number 1 with 'm' bits
  signal input in2[n]; // Binary input number 2 with 'n' bits
  // Intermediate signals for partial products, sum, carry, and final output
  signal pp[n][m+n-1]; // Array for partial products
  signal sum[m+n-1];   // Sum of partial products
  signal carry[m+n];   // Carry values
  signal output out[m+n]; // Binary output product with 'm + n' bits

  // Define the base for calculations (2^51 multiplier)
  var power = 2 ** base;

  // Loop variables
  var i;
  var j;

  // Components for less-than comparisons for input 1 and input 2
  component lt1[m];
  for (i = 0; i < m; i++) {
    lt1[i] = IsInRange(base);
    lt1[i].in <== in1[i];
    lt1[i].out === 1;
  }

  component lt2[n];
  for (i = 0; i < n; i++) {
    lt2[i] = IsInRange(base);
    lt2[i].in <== in2[i];
    lt2[i].out === 1;
  }

  // Calculate partial products (pp)
  for (i = 0; i < n; i++){
    for (j = 0; j < m+n-1; j++){
      if (j<i){
        pp[i][j] <== 0;
      }
      else if (j>=i && j<=m-1+i){
        pp[i][j] <== in1[j-i] * in2[i];
      }
      else {
        pp[i][j] <== 0;
      }
    }
  }

  // Calculate sum of partial products
  var vsum = 0;
  for (j=0; j<m+n-1; j++){
    vsum = 0;
    for (i=0; i<n; i++){
      vsum = vsum + pp[i][j];
    }
    sum[j] <== vsum;
  }

  // Initialize carry values
  carry[0] <== 0;

  // Calculate final binary product and carry
  for (j = 0; j < m+n-1; j++) {
    // Calculate the current output by adding the partial sum and carry
    var currentSum = sum[j] + carry[j];

    out[j] <-- currentSum % power; // modulo base, remainder
    carry[j + 1] <-- currentSum \ power;

    // Ensure that the sum and carry satisfy the relationship
    sum[j] + carry[j] === carry[j + 1] * power + out[j];
  }

  // Set the final carry value as the most significant bit of the output
  out[m+n-1] <== carry[m+n-1];

  // Components for less-than comparisons for the output bits
  component lt[m+n];
  component ltc[m+n];
  for(i = 0; i< m+n; i++) {
    lt[i] = IsInRange(base);
    lt[i].in <== out[i];
    lt[i].out === 1;

    // the first carry is hardcoded to zero
    // the carry is always on the base of the next chunk
    if(i > 0) {
      ltc[i] = IsInRange(base * 2);
      ltc[i].in <== carry[i];
      ltc[i].out === 1;
    }
  }
}
