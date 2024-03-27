pragma circom 2.0.0;

include "modinv.circom";
include "chunkedmul.circom";
include "modulus.circom";
include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

// Template for point compression with specific curve parameters
// Caller should ensure that the input coordinates are valid for the curve

/*
MM for audit
Template: PointCompress
Performs point compression on an elliptic curve point. Point compression reduces the size of the point representation by storing only one coordinate along with minimal additional information to recover the other coordinate.

Inputs:
- P[4][3]: The input signal representing the coordinates of the point to be compressed. The point is represented in extended coordinates (X, Y, Z, T) for efficiency in elliptic curve arithmetic. Coordinates are chunked for efficient arithmetic operations.

Outputs:
- out[256]: The output signal representing the compressed form of the point. The compressed point consists of the Y coordinate and the least significant bit of the X coordinate, packed into a 256-bit array.

Description:
- The template calculates the compressed representation of an elliptic curve point using the provided X, Y, and Z coordinates (T is not used in compression).
- The X and Y coordinates are first normalized by multiplying them with the modular inverse of Z, effectively converting the extended coordinates back to affine coordinates (x = X/Z, y = Y/Z).
- The normalized Y coordinate is then converted to a bit array, which forms the majority of the compressed point representation.
- The least significant bit of the normalized X coordinate is appended to the compressed form to enable recovery of the full point during decompression.
- Modular arithmetic ensures that the coordinates remain valid within the field defined by the curve's prime modulus.

Constraints:
- The caller is responsible for ensuring that the input coordinates are valid points on the elliptic curve and are provided in the correct chunked format.
- The template assumes that the input coordinates are in extended format and uses specific curve parameters for point compression.

Components:
- mul_x and mul_y: Perform multiplication of X and Y coordinates by the modular inverse of Z to normalize them.
- modinv_z: Calculates the modular inverse of Z.
- mod_x and mod_y: Apply modulus operation to the normalized X and Y coordinates to ensure they are within the field defined by the curve's prime modulus.
- bits_y and bits_x: Convert the normalized Y and X coordinates to bit arrays for packing into the compressed format.
*/

template PointCompress(){
    // Input: Coordinates of the point P[4][3] to be compressed
    // `PointA` is the point representing the public key on the elliptic curve (encoded in base 2^85 for brevity)
    // `PointR` is the point representing the R8 value on the elliptic curve (encoded in base 2^85)
    signal input P[4][3];
    // Output: Compressed point representation as a 256-bit array
    signal output out[256];

    // Loop variable
    var i;

    // Components for point compression
    component mul_x = ChunkedMul(3, 3, 85);
    component mul_y = ChunkedMul(3, 3, 85);
    component modinv_z = BigModInv();
    component mod_x = ModulusWith25519Chunked51(6);
    component mod_y = ModulusWith25519Chunked51(6);

    // Ensure that P[2] is a valid coordinate for the curve
    for(i=0;i<3;i++){
        modinv_z.in[i] <== P[2][i];
    }

    // Calculate compressed X and Y coordinates
    for(i=0;i<3;i++){
        mul_x.in1[i] <== P[0][i];
        mul_x.in2[i] <== modinv_z.out[i];
        mul_y.in1[i] <== P[1][i];
        mul_y.in2[i] <== modinv_z.out[i];
    }

    // Apply modulus operations to X and Y coordinates
    for(i=0;i<6;i++){
        mod_x.in[i] <== mul_x.out[i];
        mod_y.in[i] <== mul_y.out[i];
    }

    // Convert Y coordinates to bit arrays
    component bits_y[3];
    for(i=0;i<3;i++){
        bits_y[i] = Num2Bits(85);
    }
    for(i=0;i<3;i++){
        bits_y[i].in <== mod_y.out[i];
    }

    // Convert X coordinate to a bit array
    component bits_x = Num2Bits(85);
    bits_x.in <== mod_x.out[0];

    // Concatenate X and Y coordinates to form the compressed point
    for(i=0;i<85;i++){
        out[i] <== bits_y[0].out[i];
        out[i+85] <== bits_y[1].out[i];
        out[i+170] <== bits_y[2].out[i];
    }

    component bits = Num2Bits_strict();
    mod_x.out[0] ==> bits.in;
    bits.out[0] ==> out[255];

    // Note: The caller should ensure that the input coordinates are valid for the curve
    // and meet the requirements of the specific curve parameters used in this template.
}
