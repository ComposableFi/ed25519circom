pragma circom 2.0.0;
include "point-addition.circom";

// Template for a multiplexer with 2 inputs and 4 output signals

/*
MM for audit:
Template: Multiplexor2
A simple multiplexer with 2 inputs and 4 output signals, allowing selection between two sets of points based on a control signal.

Inputs:
- sel: A binary input signal used for selecting between the two input sets. Should be 0 or 1.
- in[2][4][3]: Two sets of points, each consisting of 4 points with 3 coordinates each. The points should be valid and pre-validated by the caller.

Outputs:
- out[4][3]: The selected set of points based on the 'sel' input. Outputs one of the input sets verbatim.
*/

template Multiplexor2() {
    // Input signal for selecting the input (should be 0 or 1)
    signal input sel;

    // Input signals representing the 2 sets of points (2 sets of 4 points each)
    // Caller should ensure validity of these input points
    signal input in[2][4][3];

    // Output signals for the selected set of points (4 points with 3 coordinates each)
    signal output out[4][3];

    // Loop through the 4 points and 3 coordinates
    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            // Use the selected input set (in[sel]) to output the corresponding point
            // Output = (Selected Input Point - Other Input Point) * sel + Other Input Point
            out[j][i] <== (in[1][j][i] - in[0][j][i]) * sel + in[0][j][i];
        }
    }
}

// Template for bit element multiplication with point doubling and addition

/*
MM for audit:
Template: BitElementMulAny
Performs bit-element multiplication which involves point doubling and addition based on a selection signal.

Inputs:
- sel: A binary signal dictating the operation. 0 for doubling, 1 for addition.
- dblIn[4][3]: Input points for the doubling operation.
- addIn[4][3]: Input points for the addition operation.

Outputs:
- dblOut[4][3]: Result of the point doubling operation.
- selectOut[4][3]: Result of the selected operation (either doubling or addition).

Components:
- doubler: Component for point doubling.
- adder: Component for point addition.
- selector: Multiplexor for selecting the result based on 'sel' input.

Description:
- The template orchestrates point doubling and addition operations based on the input selection signal. The 'dblIn' points are always doubled, and the 'addIn' points are added only if 'sel' is 1. The result of the operation indicated by 'sel' is then outputted.
*/

template BitElementMulAny() {
    // Input signal for selecting the operation (should be 0 for doubling, 1 for addition)
    signal input sel;

    // Input signals representing the points for doubling and addition
    // Caller should ensure validity of these input points
    signal input dblIn[4][3]; // Points for doubling
    signal input addIn[4][3]; // Points for addition

    // Output signals for the result of doubling and the selection outcome
    signal output dblOut[4][3]; // Result of doubling
    signal output selectOut[4][3]; // Selection outcome

    // Components for point doubling, point addition, and multiplexer
    component doubler = DoublePt();
    component adder = PointAdd();
    component selector = Multiplexor2();

    var i;

    // Connect the 'sel' input to the selector component
    sel ==> selector.sel;

    // Connect the input points for doubling to the doubler component
    for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 3; j++) {
            dblIn[i][j] ==> doubler.P[i][j];
        }
    }

    // Connect the output of the doubler component to the input points for addition
    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            doubler.out_2P[j][i] ==> adder.P[j][i];
        }
    }

    // Connect the input points for addition to the adder component
    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            addIn[j][i] ==> adder.Q[j][i];
        }
    }

    // Connect the input and output of the components to the multiplexer
    for (var j = 0; j < 2; j++) {
        for (var i = 0; i < 4; i++) {
            for (var k = 0; k < 3; k++) {
                if (j == 0) {
                    addIn[i][k] ==> selector.in[j][i][k];
                } else {
                    adder.R[i][k] ==> selector.in[j][i][k];
                }
            }
        }
    }

    // Connect the outputs of the doubler and selector components to the template outputs
    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            doubler.out_2P[j][i] ==> dblOut[j][i];
            selector.out[j][i] ==> selectOut[j][i];
        }
    }
}

// Template for scalar multiplication of a point

/*
MM for audit:
Template: ScalarMul
Performs scalar multiplication of a point on an elliptic curve using the double-and-add method.

Inputs:
- s[255]: A 255-bit scalar value.
- P[4][3]: A point on the curve to be multiplied by 's'. The point must be valid and pre-validated by the caller.

Outputs:
- sP[4][3]: The result of scalar multiplication 'sP', where 'P' is multiplied by the scalar 's'.

Description:
- The template iteratively performs point doubling and addition based on each bit of the scalar 's'. Starting from the least significant bit of 's', the template doubles the point and conditionally adds the original point based on the bit value. This process is repeated for each bit of 's' to obtain the final result 'sP'.
- The final operation is conditional based on the most significant bit of 's', using a multiplexer to select between the last doubled point and the result of the final addition.

Components:
- bits[]: An array of `BitElementMulAny` components used to perform iterative doubling and conditional addition.
- sub_x, sub_t: Components for subtracting 'P' from the prime 'p' for the final addition operation.
- finaladder: Component for the final point addition operation.
- lastSel: A multiplexer for selecting the final operation based on the most significant bit of 's'.
*/

template ScalarMul(){
    // Input signal for the scalar value 's' (should be a 255-bit scalar)
    signal input s[255];
    // Input signal for the point 'P' to be multiplied
    // Caller should ensure the validity of this input point
    signal input P[4][3];
    // Output signal for the result of scalar multiplication 'sP'
    signal output sP[4][3];

    // Array to store components for bit element multiplication
    component bits[254];

    var i;
    var j;

    // Create the first bit element multiplication component
    bits[0] = BitElementMulAny();
    for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 4; j++) {
            bits[0].dblIn[j][i] <== P[j][i];
            bits[0].addIn[j][i] <== P[j][i];
        }
    }
    bits[0].sel <== s[1];

    // Create the remaining bit element multiplication components
    for (var i = 1; i < 254; i++) {
        bits[i] = BitElementMulAny();
        for (var j = 0; j < 3; j++) {
            for (var k = 0; k < 4; k++) {
                bits[i - 1].dblOut[k][j] ==> bits[i].dblIn[k][j];
                bits[i - 1].selectOut[k][j] ==> bits[i].addIn[k][j];
            }
        }
        s[i + 1] ==> bits[i].sel;
    }

    // Prime 'p' for point addition
    var prime_p[3] = [38685626227668133590597613, 38685626227668133590597631, 38685626227668133590597631];
    // Subtract 'P' from 'p' for the final addition
    component sub_x = ChunkedSub85(3);
    for(i=0;i<3;i++){
        sub_x.a[i] <== prime_p[i];
        sub_x.b[i] <== P[0][i];
    }
    // Subtract 'P' from 'p' for the final addition
    component sub_t = ChunkedSub85(3);
    for(i=0;i<3;i++){
        sub_t.a[i] <== prime_p[i];
        sub_t.b[i] <== P[3][i];
    }
    // Final point addition component
    component finaladder = PointAdd();
    for(i=0;i<3;i++){
        for (var j = 0; j < 4; j++) {
            finaladder.P[j][i] <== bits[253].selectOut[j][i];
        }

        finaladder.Q[0][i] <== sub_x.out[i];
        finaladder.Q[1][i] <== P[1][i];
        finaladder.Q[2][i] <== P[2][i];
        finaladder.Q[3][i] <== sub_t.out[i];
    }

    // Selector for the last operation (doubling or addition)
    component lastSel = Multiplexor2();
    s[0] ==> lastSel.sel;

    for (i = 0; i < 3; i++) {
        for (j = 0; j < 4; j++) {
            finaladder.R[j][i] ==> lastSel.in[0][j][i];
            bits[253].selectOut[j][i] ==> lastSel.in[1][j][i];
        }
    }

    // Output the final result of scalar multiplication
    for(i = 0; i < 3; i++){
        for (j = 0; j < 4; j++) {
            sP[j][i] <== lastSel.out[j][i];
        }
    }
}
