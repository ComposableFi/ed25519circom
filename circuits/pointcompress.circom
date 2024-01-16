pragma circom 2.0.0;

include "modinv.circom";
include "chunkedmul.circom";
include "modulus.circom";
// include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

// Template for point compression with specific curve parameters
// Caller should ensure that the input coordinates are valid for the curve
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
    /*var tmp = mod_x.out[0] & 1;
    out[255] <-- mod_x.out[0] & 1; 
    // out[255] can not be arbitrary value
    var tmp2 = tmp - out[255];
    component isZero = IsZero();
    isZero.in <-- tmp2;
    isZero.out === 1;*/
    
    /// CVF 14
    out[255] <== mod_x.out[0] & 1;
    out[255] * (out[255] - 1) === 0;

    // Note: The caller should ensure that the input coordinates are valid for the curve
    // and meet the requirements of the specific curve parameters used in this template.
}
