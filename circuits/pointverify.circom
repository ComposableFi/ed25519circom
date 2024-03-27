pragma circom 2.0.0;

include "chunkedadd.circom";
include "chunkedmul.circom";
include "chunkedsub.circom";
include "modulus.circom";
include "modinv.circom";
include "range.circom";

// Template for validating the correctness of an extended Twisted Edwards curve point
//
// 1. Witness input
//
// a. P := [x, y, z, t]

// 2. Constants
//
// a. D := Edwards `d` value, equal to `-121665/121666 mod p`.
//
// 3. Constraints
//
// a. for (i, j), P[i][j] < 2^85
// b. x ⋅ y === z ⋅ t
// c. z² ⋅ (y² - x²) === z⁴ + D ⋅ x² ⋅ y²

/*
MM for audit:
Template: PointVerify
Validates the correctness of an extended Twisted Edwards curve point. This template checks that a given point satisfies the curve equation in extended coordinates.

Inputs:
- P[4][3]: The input signal representing the point coordinates in extended format (X, Y, Z, T). Each coordinate is divided into 3 chunks for efficient arithmetic operations.

Constants:
- D: The Edwards 'd' value, a curve parameter, equal to `-121665/121666 mod p`. Represented in 3 chunks similar to point coordinates.

Constraints:
- Each chunk of the point coordinates must be less than 2^85.
- The point must satisfy the curve equation in extended coordinates: `x*y === z*t` and `z^2 * (y^2 - x^2) === z^4 + D * x^2 * y^2`.

Description:
- The template first checks that all chunks of the point coordinates are within the valid range using `IsInRange` components.
- It then calculates the necessary products of the coordinates (`xy`, `zt`, `x^2`, `y^2`, `z^2`) using `ChunkedMul` components and applies the modulus operation to each result to ensure they are within the field defined by the curve's prime modulus.
- The template verifies that `xy === zt` to ensure the point satisfies the first part of the curve equation in extended coordinates.
- For the second part of the curve equation, the template calculates `z^4`, `x^2 * y^2`, and `y^2 - x^2`, and then computes `lhs = z^2 * (y^2 - x^2)` and `rhs = z^4 + D * x^2 * y^2`. It verifies that `lhs === rhs`, thus ensuring the point satisfies the entire curve equation in extended coordinates.

Components:
- `range[][]`: Ensures each chunk of the point coordinates is within the valid range.
- `xy`, `zt`, `x2`, `y2`, `z2`: Calculate products of the coordinates necessary for verifying the curve equation.
- `mod_xy`, `mod_zt`, `mod_x2`, `mod_y2`, `mod_z2`: Apply modulus operations to the products of the coordinates.
- `z4`, `x2y2`, `y2_sub_x2`, `lhs`: Calculate intermediate values for verifying the second part of the curve equation.
- `mod_lhs`, `mod_x2y2`, `mod_z4`, `dx2y2`, `mod_dx2y2`, `rhs`: Further calculate and verify the second part of the curve equation.

Note: The caller is responsible for ensuring that the input coordinates represent a valid point on the elliptic curve. The template focuses on verifying the correctness of the point with respect to the curve equation and does not perform full validation of the point's membership on the curve.
*/

template PointVerify() {
  var base = 85;
  var d[3] = [2232119870121729142126755, 4588882331281594726377994, 24787023429535526392377808];

  signal input P[4][3];

  component range[4][3];
  for (var i = 0; i < 4; i++) {
    for (var j = 0; i < 3; i++) {
      range[i][j] = IsInRange(85);
      range[i][j].in <== P[i][j];
      range[i][j].out === 1;
    }
  }

  component xy = ChunkedMul(3, 3, base);
  component zt = ChunkedMul(3, 3, base);
  component x2 = ChunkedMul(3, 3, base);
  component y2 = ChunkedMul(3, 3, base);
  component z2 = ChunkedMul(3, 3, base);

  for (var i = 0; i < 3; i++) {
    xy.in1[i] <== P[0][i];
    xy.in2[i] <== P[1][i];

    zt.in1[i] <== P[2][i];
    zt.in2[i] <== P[3][i];

    x2.in1[i] <== P[0][i];
    x2.in2[i] <== P[0][i];

    y2.in1[i] <== P[1][i];
    y2.in2[i] <== P[1][i];

    z2.in1[i] <== P[2][i];
    z2.in2[i] <== P[2][i];
  }

  component mod_xy = ModulusWith25519Chunked51(6);
  component mod_zt = ModulusWith25519Chunked51(6);
  component mod_x2 = ModulusWith25519Chunked51(6);
  component mod_y2 = ModulusWith25519Chunked51(6);
  component mod_z2 = ModulusWith25519Chunked51(6);

  for (var i = 0; i < 6; i++) {
    mod_xy.in[i] <== xy.out[i];
    mod_zt.in[i] <== zt.out[i];
    mod_x2.in[i] <== x2.out[i];
    mod_y2.in[i] <== y2.out[i];
    mod_z2.in[i] <== z2.out[i];
  }

  for (var i = 0; i < 3; i++) {
    mod_xy.out[i] === mod_zt.out[i];
  }

  component z4 = ChunkedMul(3, 3, base);
  component x2y2 = ChunkedMul(3, 3, base);
  component y2_sub_x2 = ChunkedSub85(3);
  component lhs = ChunkedMul(3, 3, base);

  for (var i = 0; i < 3; i++) {
    z4.in1[i] <== mod_z2.out[i];
    z4.in2[i] <== mod_z2.out[i];

    x2y2.in1[i] <== mod_x2.out[i];
    x2y2.in2[i] <== mod_y2.out[i];

    y2_sub_x2.a[i] <== mod_y2.out[i];
    y2_sub_x2.b[i] <== mod_x2.out[i];
  }

  for (var i = 0; i < 3; i++) {
    lhs.in1[i] <== mod_z2.out[i];
    lhs.in2[i] <== y2_sub_x2.out[i];
  }

  component mod_lhs = ModulusWith25519Chunked51(6);
  component mod_x2y2 = ModulusWith25519Chunked51(6);
  component mod_z4 = ModulusWith25519Chunked51(6);

  for (var i = 0; i < 6; i++) {
    mod_lhs.in[i] <== lhs.out[i];
    mod_x2y2.in[i] <== x2y2.out[i];
    mod_z4.in[i] <== z4.out[i];
  }

  component dx2y2 = ChunkedMul(3, 3, base);

  for (var i = 0; i < 3; i++) {
    dx2y2.in1[i] <== d[i];
    dx2y2.in2[i] <== mod_x2y2.out[i];
  }

  component mod_dx2y2 = ModulusWith25519Chunked51(6);

  for (var i = 0; i < 6; i++) {
    mod_dx2y2.in[i] <== dx2y2.out[i];
  }

  component rhs = ChunkedAdd85(3);

  for (var i = 0; i < 3; i++) {
    rhs.a[i] <== mod_z4.out[i];
    rhs.b[i] <== mod_dx2y2.out[i];
  }

  // TODO double check if its ok to skip underflow and addition carry

  for (var i = 0; i < 3; i++) {
    mod_lhs.out[i] === rhs.out[i];
  }
}
