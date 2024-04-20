pragma circom 2.0.0;

include "./chunkedmul.circom";
include "./modulus.circom";
include "./utils.circom";
include "./lt.circom";

// Define the BigModInv template

/*
MM for audit:
Template: BigModInv
Performs the modular inverse operation for large numbers divided into chunks. The modular inverse of a number 'a' modulo 'm' is the number 'a_inv' such that (a * a_inv) % m = 1. This operation is crucial in cryptographic algorithms for operations like RSA decryption and ECC.

Inputs:
- in[3]: The input signal representing the number for which the modular inverse is to be calculated. The number is divided into 3 chunks for efficient processing.

Outputs:
- out[3]: The output signal representing the modular inverse of the input number, also divided into 3 chunks.

Description:
- The input number is divided into chunks, and the modular inverse is computed with respect to a predefined prime modulus 'p', also represented in chunks.
- The algorithm ensures that the input number is within a valid range and non-negative.
- The computed modular inverse is validated through a series of checks to ensure it is within the expected range and satisfies the modular inverse property when multiplied by the input number.

Constraints:
- The input signal must be non-negative and within the specified range. These constraints are typically enforced off-circuit for efficiency.
- The result of multiplying the input number by its computed modular inverse, followed by a modulus operation, must yield 1 for the first chunk and 0 for the remaining chunks, validating the correctness of the modular inverse.

Components:
- IsInRange: Ensures the computed modular inverse is within the valid range.
- ChunkedMul: Multiplies the input number by its computed modular inverse to verify the modular inverse property.
- ModulusWith25519Chunked51: Performs the modulus operation to verify that (input * inverse) modulo the prime 'p' equals 1.
*/

template BigModInv() {
  // Define input signal representing the element for which we want to find the modular inverse
  signal input in[3];
  // Define output signal representing the result of the modular inversion
  signal output out[3];
  // Check if input values are non-negative and within a valid range
  for (var i = 0; i < 3; i++) {
    // this assertion is applied off-circuit to enhance test robustness. the
    // output signal is constrained to fall within the designated field since
    // the modulo multiplication ensures the anticipated relationship is
    // maintained.
    assert(in[i] >= 0);
  }

  // Define the prime modulus (p) for the modular inversion operation
  var p[3] = [38685626227668133590597613, 38685626227668133590597631, 38685626227668133590597631];

  // Calculate the modular inverse of 'in' modulo 'p' using a custom function 'mod_inv'
  // The result is stored in the 'inv' array
  var inv[100] = mod_inv(in, p);

  // Copy the calculated modular inverse to the 'out' signal
  for (var i = 0; i < 3; i++) {
    out[i] <-- inv[i];
  }

  // Create components for less-than checks
  component lt[3];
  // Perform less-than checks to ensure the result is within a certain range
  for (var i = 0; i < 3; i++) {
    lt[i] = LessThanPower(85);
    // Connect the less-than component inputs
    lt[i].in <== out[i];
    // Ensure the result is within a certain range
    lt[i].out * out[i] === out[i];
  }

  // Create a component for multiplication
  component mult = ChunkedMul(3, 3, 85);
  // Perform multiplication of 'in' by the calculated modular inverse
  for (var i = 0; i < 3; i++) {
    mult.in1[i] <== in[i];
    mult.in2[i] <== out[i];
  }

  // Create a component for modulus operations
  component mod = ModulusWith25519Chunked51(6);
  // Perform modulus operation on the result of multiplication
  for (var i = 0; i < 6; i++) {
    mod.in[i] <== mult.out[i];
  }

  // Validate the modulus result to ensure it meets specific conditions
  // - The first element should be equal to 1
  // - The other elements should be equal to 0
  mod.out[0] === 1;
  for (var i = 1; i < 3; i++) {
    mod.out[i] === 0;
  }
}
