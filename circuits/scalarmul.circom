pragma circom 2.0.0;
include "point-addition.circom";

template Multiplexor2() {
    signal input sel;
    signal input in[2][4][3];
    signal output out[4][3];

    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            out[j][i] <== (in[1][j][i] - in[0][j][i]) * sel + in[0][j][i];
        }
    }
}

template BitElementMulAny() {
    signal input sel;
    signal input dblIn[4][3];
    signal input addIn[4][3];
    signal output dblOut[4][3];
    signal output selectOut[4][3];

    component doubler = DoublePt();
    component adder = PointAdd();
    component selector = Multiplexor2();

    var i;

    sel ==> selector.sel;

    for (var i = 0; i < 4; i++) {
        for (var j = 0; j < 3; j++) {
            dblIn[i][j] ==> doubler.P[i][j];
        }
    }

    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            doubler.out_2P[j][i] ==> adder.P[j][i];
        }
    }

    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            addIn[j][i] ==> adder.Q[j][i];
        }
    }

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

    for (var j = 0; j < 4; j++) {
        for (var i = 0; i < 3; i++) {
            doubler.out_2P[j][i] ==> dblOut[j][i];
            selector.out[j][i] ==> selectOut[j][i];
        }
    }
}

template ScalarMul(){
    signal input s[255];
    signal input P[4][3];
    signal output sP[4][3];

    component bits[254];

    var i;
    var j;

    bits[0] = BitElementMulAny();
    for(i=0;i<3;i++){
        bits[0].dblIn[0][i] <== P[0][i];
        bits[0].dblIn[1][i] <== P[1][i];
        bits[0].dblIn[2][i] <== P[2][i];
        bits[0].dblIn[3][i] <== P[3][i];

        bits[0].addIn[0][i] <== P[0][i];
        bits[0].addIn[1][i] <== P[1][i];
        bits[0].addIn[2][i] <== P[2][i];
        bits[0].addIn[3][i] <== P[3][i];
    }
    bits[0].sel <== s[1];

    for(i=1;i<254;i++){
        bits[i] = BitElementMulAny();
        for(j=0;j<3;j++){
            bits[i-1].dblOut[0][j] ==> bits[i].dblIn[0][j];
            bits[i-1].dblOut[1][j] ==> bits[i].dblIn[1][j];
            bits[i-1].dblOut[2][j] ==> bits[i].dblIn[2][j];
            bits[i-1].dblOut[3][j] ==> bits[i].dblIn[3][j];

            bits[i-1].selectOut[0][j] ==> bits[i].addIn[0][j];
            bits[i-1].selectOut[1][j] ==> bits[i].addIn[1][j];
            bits[i-1].selectOut[2][j] ==> bits[i].addIn[2][j];
            bits[i-1].selectOut[3][j] ==> bits[i].addIn[3][j];
        }

        s[i+1] ==> bits[i].sel;
    }

    var prime_p[3] = [38685626227668133590597613, 38685626227668133590597631, 38685626227668133590597631];
    component sub_x = ChunkedSub(3, 85);
    for(i=0;i<3;i++){
        sub_x.a[i] <== prime_p[i];
        sub_x.b[i] <== P[0][i];
    }
    component sub_t = ChunkedSub(3, 85);
    for(i=0;i<3;i++){
        sub_t.a[i] <== prime_p[i];
        sub_t.b[i] <== P[3][i];
    }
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
    component lastSel = Multiplexor2();
    s[0] ==> lastSel.sel;
    
    for (i = 0; i < 3; i++) {
        for (j = 0; j < 4; j++) {
            finaladder.R[j][i] ==> lastSel.in[0][j][i];
            bits[253].selectOut[j][i] ==> lastSel.in[1][j][i];
        }
    }

    for(i = 0; i < 3; i++){
        for (j = 0; j < 4; j++) {
            sP[j][i] <== lastSel.out[j][i];
        }
    }
}
