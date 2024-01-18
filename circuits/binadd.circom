pragma circom 2.0.0;

template BinAdd(nBits){
    // Ensure nBits is a non-negative integer
    assert(nBits > 0);
    // Define two input arrays of nBits each
    signal input in[2][nBits];
    // Define an output array of nBits+1
    signal output out[nBits+1];
    var i;
    // Create an array of full adder components
    component addking[nBits];
    
    // Initialize the carry input of the first full adder to 0
    addking[0] = fulladder();
    addking[0].carry <== 0;
    addking[0].bit1 <== in[0][0];
    addking[0].bit2 <== in[1][0];
    out[0] <== addking[0].val;

    // Perform binary addition for each bit
    for(i=1;i<nBits;i++){
        addking[i] = fulladder();
        addking[i].bit1 <== in[0][i];
        addking[i].bit2 <== in[1][i];
        addking[i].carry <== addking[i-1].carry_out;
        out[i] <== addking[i].val;
    }

    // Set the output for the last bit to the carry-out of the last full adder
    out[nBits] <== addking[nBits-1].carry_out;
}

template BinAddIrregular(mBits, nBits) {
    // Ensure nBits is greater than 0
    assert(nBits > 0);
    // Ensure mBits is greater than nBits
    assert(mBits > nBits);

    // Define input signal in1 with mBits
    signal input in1[mBits];
    // Define input signal in2 with nBits
    signal input in2[nBits];

    // Define output signal out with mBits+1
    signal output out[mBits+1];
    var i;
    component addking[nBits];
    component addcarry[mBits-nBits];

    // Initialize full adder components
    for(i=0;i<nBits;i++){
        addking[i] = fulladder();
    }

    // Initialize carry components
    for(i=0;i<mBits-nBits;i++){
        addcarry[i] = onlycarry();
    }

    addking[0].carry <== 0;
    addking[0].bit1 <== in1[0];
    addking[0].bit2 <== in2[0];
    out[0] <== addking[0].val;

    for(i=1; i<nBits; i++){
        addking[i].bit1 <== in1[i];
        addking[i].bit2 <== in2[i];
        addking[i].carry <== addking[i-1].carry_out;
        out[i] <== addking[i].val;
    }

    addcarry[0].carry <== addking[nBits-1].carry_out;
    addcarry[0].bit <== in1[nBits];
    out[nBits] <== addcarry[0].val;

    for(i=1; i<mBits-nBits; i++){
        addcarry[i].bit <== in1[nBits+i];
        addcarry[i].carry <== addcarry[i-1].carry_out;
        out[nBits + i] <== addcarry[i].val;
    }

    out[mBits] <== addcarry[mBits-nBits-1].carry_out;
}

template fulladder() {
    // Define boolean input signals
    signal input bit1;
    signal input bit2;
    signal input carry;

    // Define boolean output signals
    signal output val;
    signal output carry_out;

    // constrain the left side
    bit1 * (bit1 - 1) === 0;
    bit2 * (bit2 - 1) === 0;
    carry * (carry - 1) === 0;

    signal xor;
    signal carryOutVal;

    // xor <-- bit1 + bit2 + carry - 2 * (bit1 * bit2 + bit1 * carry + bit2 * carry) + 4 * bit1 * bit2 * carry;
    // carryOutVal <-- bit1 * bit2 + bit1 * carry + bit2 * carry - 2 * bit1 * bit2 * carry;

    // bit2 + carry
    signal bit2Carray;
    // bit2 * carry
    signal bit2MulCarry;
    // bit1 * bit2
    signal bit1MulBit2;
    // bit1 * bit2 * carry
    signal bit1MulBit2MulCarry;

    bit2Carray <== bit2 + carry;
    bit2MulCarry <== bit2 * carry;
    bit1MulBit2 <== bit1 * bit2;
    bit1MulBit2MulCarry <== bit1MulBit2 * carry;

    xor <== bit1 + bit2Carray - 2 * (bit1 * bit2Carray + bit2MulCarry) + 4 * bit1MulBit2MulCarry;
    carryOutVal <== bit1 * bit2Carray + bit2MulCarry - 2 * bit1MulBit2MulCarry;

    // Calculate val using XOR operation
    val <== xor;
    // Assert that val is a boolean (0 or 1)
    val * (val - 1) === 0;
    // Calculate the carry-out using simplified expression
    carry_out <== carryOutVal;
    // Assert that carry_out is a boolean (0 or 1)
    carry_out * (carry_out - 1) === 0;
}

template onlycarry() {
    // Define boolean input signals
    signal input bit;
    signal input carry;

    // Define boolean output signals
    signal output val;
    signal output carry_out;

    // constrain the left side
    bit * (bit - 1) === 0;
    carry * (carry - 1) === 0;

    // Calculate the result of the addition modulo 2 using simplified expression
    val <== bit + carry - 2 * bit * carry;

    // Assert that val is a boolean (0 or 1)
    val * (val - 1) === 0;

    // Calculate the carry-out using simplified expression
    carry_out <== bit * carry;

    // Assert that carry_out is a boolean (0 or 1)
    carry_out * (carry_out - 1) === 0;
}

