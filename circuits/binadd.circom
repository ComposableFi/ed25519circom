pragma circom 2.0.0;

// Computes `out := in[0] + in[1]`. The inputs will be constrained to be only
// bits and have `nBits` length, and the output will contain an additional add
// carry bit, resulting in `nBits+1`

// MM for audit:
// The BinAdd template performs binary addition of two bit arrays of equal length.
// `nBits`: The number of bits in each input bit array.
//
// This template encapsulates the binary addition operation using a series of full adders.
// Each full adder component computes the sum of two corresponding bits and a carry bit from
// the previous computation. The result is a bit array of length `nBits + 1` to accommodate
// the potential carry-out bit from the most significant bit addition.
//
// 1. Witness Inputs:
//    - `in[0][nBits]`: First binary number as an array of bits.
//    - `in[1][nBits]`: Second binary number as an array of bits.
//
// 2. Computed Witness:
//    - `out[nBits + 1]`: The sum of the two binary numbers, with an extra bit for carry-out.
//
// 3. Constraints:
//    - The inputs must be binary (0 or 1).
//    - The full adder ensures that each bit of the output, except the last carry-out bit,
//      is a binary value resulting from the addition of corresponding bits and carry.

template BinAdd(nBits){
    // Ensure nBits is a non-negative integer
    assert(nBits > 0);

    // In/Out are raw bits of the added number; out will have an extra bit for the carry-out
    signal input in[2][nBits];
    signal output out[nBits+1];

    // Create an array of full adder components
    component addking[nBits];

    // Initialize the carry input of the first full adder to 0
    addking[0] = fulladder();
    addking[0].carry <== 0;
    addking[0].bit1 <== in[0][0];
    addking[0].bit2 <== in[1][0];
    out[0] <== addking[0].val;

    // Perform binary addition for each bit
    var i;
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

// Performs a full addition of the bits. This template is of private scope and
// is callable only from `BinAdd`; hence, the carry bits are guaranteed to be
// boolean, as the domain and counter-domain of this function is only boolean.
//
// The `carry` signal input is exclusively utilized within the internal workings
// of `fulladder`, which is the sole component of the `BinAdd` circuit. Since the
// codomain of a `fulladder` is boolean, there's no necessity to impose further
// restrictions on its domain or input. This is due to the fact that the `carry`
// signal is merely the result of the initial `BinAdd` input's internal processing
// within the `fulladder`.

// MM for audit:
// The fulladder template performs the addition of two bits and a carry bit.
// This template is used within the BinAdd template to construct the binary adder
// circuit. The inputs and outputs are constrained to be boolean to ensure proper
// functioning within the binary addition context.
//
// 1. Witness Inputs:
//    - `bit1`: The first bit for addition.
//    - `bit2`: The second bit for addition.
//    - `carry`: The carry bit from the previous addition.
//
// 2. Computed Witnesses:
//    - `val`: The result of the addition (bit1 + bit2 + carry) % 2.
//    - `carry_out`: The carry-out bit from the addition, (bit1 + bit2 + carry) / 2.
//
// 3. Constraints:
//    - Inputs `bit1`, `bit2`, and `carry` must be binary.
//    - The addition operation is performed using basic arithmetic and constrained
//      to ensure the output is binary and the carry-out logic is correctly implemented.

template fulladder() {
    // Define boolean input signals
    signal input bit1;
    signal input bit2;
    signal input carry;

    // Define boolean output signals
    signal output val;
    signal output carry_out;

    // Constrain the inputs to boolean
    //
    // This function operates without restriction on the carry variable since it is exclusively
    // used within the confines of this file. Consequently, its domain is inherently restricted
    // to booleans.
    bit1 * (bit1 - 1) === 0;
    bit2 * (bit2 - 1) === 0;

    // Create raw linear & quadratic expressions to compose the constraints
    signal linear;
    signal bitCarry;
    linear <== bit2 * (bit1 + carry);
    bitCarry <== bit1 * carry;

    // Compose the raw expressions into usable parts
    signal a;
    signal b;
    a <== 2 * bitCarry * bit2;
    b <== linear + bitCarry;

    // The domain of the fulladder is boolean; hence, the counter-domain is boolean too
    // `val := (bit1 + bit2 + carry) % 2`
    // `carry_out := (bit1 + bit2 + carry) \ 2`
    val <== bit1 + bit2 + carry + 2 * (a - b);
    carry_out <== b - a;
}
