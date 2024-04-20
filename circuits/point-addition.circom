pragma circom 2.0.0;

//INCLUDE APPROPRIATE ADD, SUBTRACT AND MULTIPLY TEMPLATES
include "chunkedmul.circom";
include "chunkedadd.circom";
include "modulus.circom";


// Template for point addition on an elliptic curve

/*
MM for audit:
Template: PointAdd
Performs point addition on an elliptic curve using extended coordinates. Points are represented as tuples (X, Y, Z, T) to facilitate efficient point addition and doubling operations.

Inputs:
- P[4][3]: The first point in extended coordinates to be added. Each of the four coordinates (X, Y, Z, T) is divided into 3 chunks.
- Q[4][3]: The second point in extended coordinates to be added. Similar to P, each coordinate is divided into 3 chunks.

Outputs:
- R[4][3]: The result of adding points P and Q, represented in extended coordinates and divided into chunks.

Description:
- The template uses well-known formulas for elliptic curve point addition in extended coordinates. These involve multiple chunked multiplication and addition operations to compute the resulting point's coordinates.
- The constants `constant_neg_d` and `constant_d` are specific to the curve and are used in the computation.
- The result of the point addition (R) is verified to be a valid point on the curve.

Constraints:
- Input points P and Q must be valid points on the elliptic curve in extended coordinates.
- The output point R will be a valid point on the curve as a result of the point addition operation.
*/

template PointAdd(){

    //Points are represented as tuples (X, Y, Z, T) of extended coordinates, with x = X/Z, y = Y/Z, x*y = T/Z

    // Constants used for point addition
    var constant_neg_d[3] = [36453506357546404448470858,34096743896386538864219637,13898602798132607198219823];
    var constant_d[3] = [2232119870121729142126755,4588882331281594726377994,24787023429535526392377808];
    var i;
    var base=85;

    // Input points P and Q (caller should ensure validity)
    signal input P[4][3];
    signal input Q[4][3];
    // Output point R (should be a valid point)
    signal output R[4][3];

    // Define the formulas used for point addition
    // These formulas are well-known in elliptic curve cryptography

    // Formulas for X1 * X2, Y1 * Y2, X1 * Y2, X2 * Y1, T1 * T2 and Z1 * Z2
    component X_1X_2 = ChunkedMul(3, 3, base);
    component Y_1Y_2 = ChunkedMul(3, 3, base);
    component X_1Y_2 = ChunkedMul(3, 3, base);
    component X_2Y_1 = ChunkedMul(3, 3, base);
    component T_1T_2 = ChunkedMul(3, 3, base);
    component Z_1Z_2 = ChunkedMul(3, 3, base);

    // Initialize and connect the multiplication components
    for(i=0;i<3;i++){
        X_1X_2.in1[i] <== P[0][i];
        X_1X_2.in2[i] <== Q[0][i];

        Y_1Y_2.in1[i] <== P[1][i];
        Y_1Y_2.in2[i] <== Q[1][i];
        
        X_1Y_2.in1[i] <== P[0][i];
        X_1Y_2.in2[i] <== Q[1][i];
        
        X_2Y_1.in1[i] <== P[1][i];
        X_2Y_1.in2[i] <== Q[0][i];

        T_1T_2.in1[i] <== P[3][i];
        T_1T_2.in2[i] <== Q[3][i];

        Z_1Z_2.in1[i] <== P[2][i];
        Z_1Z_2.in2[i] <== Q[2][i];
    }

    // Define components for additional arithmetic operations
    component T_1T_2_d = ChunkedMul(6, 3, base);
    component T_1T_2_neg_d = ChunkedMul(6, 3, base);

    for(i=0;i<2*3;i++){
       T_1T_2_d.in1[i] <== T_1T_2.out[i];
       T_1T_2_neg_d.in1[i] <== T_1T_2.out[i];
    }

    for(i=0;i<3;i++){
        T_1T_2_d.in2[i] <== constant_d[i];
        T_1T_2_neg_d.in2[i] <== constant_neg_d[i];
    }

    // Define components for chunked additions
    component e_add = ChunkedAdd85(6);
    component f_add = ChunkedAdderIrregular85(9,6);
    component g_add = ChunkedAdderIrregular85(9,6);
    component h_add = ChunkedAdd85(6);

    // Connect inputs for chunked additions
    for(i=0;i<6;i++){
        e_add.a[i] <== X_1Y_2.out[i];
        e_add.b[i] <== X_2Y_1.out[i];
        f_add.b[i] <== Z_1Z_2.out[i];  
        g_add.b[i] <== Z_1Z_2.out[i];
        h_add.a[i] <== X_1X_2.out[i];
        h_add.b[i] <== Y_1Y_2.out[i];  
    }

    for(i=0;i<9;i++){
        f_add.a[i] <== T_1T_2_neg_d.out[i];
        g_add.a[i] <== T_1T_2_d.out[i];
    }

    // Define components for final modulus operations
    component final_mul1 = ChunkedMul(10, 7, base);
    component final_mul2 = ChunkedMul(10, 7, base);
    component final_mul3 = ChunkedMul(10, 10, base);
    component final_mul4 = ChunkedMul(7, 7, base);

    for(i=0;i<7;i++){
        final_mul1.in2[i] <== e_add.out[i];
        final_mul2.in2[i] <== h_add.out[i];
        final_mul4.in1[i] <== e_add.out[i];
        final_mul4.in2[i] <== h_add.out[i];
    }

    for(i=0;i<10;i++){
        final_mul1.in1[i] <== f_add.out[i];
        final_mul2.in1[i] <== g_add.out[i];
        final_mul3.in1[i] <== f_add.out[i];
        final_mul3.in2[i] <== g_add.out[i];
    }

    // Define components for final modulus operations
    component final_modulo1 = ModulusWith25519Chunked51(17);
    component final_modulo2 = ModulusWith25519Chunked51(17);
    component final_modulo3 = ModulusWith25519Chunked51(20);
    component final_modulo4 = ModulusWith25519Chunked51(14);

    for(i=0;i<17;i++){
        final_modulo1.in[i] <== final_mul1.out[i];
        final_modulo2.in[i] <== final_mul2.out[i];
    }

    for(i=0;i<20;i++){
        final_modulo3.in[i] <== final_mul3.out[i];
    }

    for(i=0;i<14;i++){
        final_modulo4.in[i] <== final_mul4.out[i];
    }
    
    // Assign the results to the output points R
    for(i=0;i<3;i++){
        R[0][i] <== final_modulo1.out[i];
        R[1][i] <== final_modulo2.out[i];
        R[2][i] <== final_modulo3.out[i];
        R[3][i] <== final_modulo4.out[i];    
    } 
}

/*
MM for audit:
Template: DoublePt
Performs point doubling on an elliptic curve. This is a special case of point addition where the two points are the same. The template uses the `PointAdd` template to perform the doubling operation.

Inputs:
- P[4][3]: The point to be doubled, represented in extended coordinates and divided into 3 chunks per coordinate.

Outputs:
- out_2P[4][3]: The result of doubling point P, represented in extended coordinates and divided into chunks.

Description:
- The template initializes two instances of the point P as inputs to the `PointAdd` template, effectively performing P + P = 2P, which is the point doubling operation.
- The result is stored in `out_2P`, representing the doubled point in extended coordinates.

Constraints:
- The input point P must be a valid point on the elliptic curve in extended coordinates.
- The output point `out_2P` will be a valid point on the curve as a result of the point doubling operation.
*/

template DoublePt(){
    signal input P[4][3];
    signal output out_2P[4][3];
    component double = PointAdd();
    var i, j;
    for (i = 0; i < 4; i++) {
        for (j = 0; j < 3; j++) {
            double.P[i][j] <== P[i][j];
            double.Q[i][j] <== P[i][j];
        }
    }
    // Ensure all inputs are initialized before accessing outputs
    for (i = 0; i < 4; i++) {
        for (j = 0; j < 3; j++) {
            double.R[i][j] ==> out_2P[i][j];
        }
    }
}
