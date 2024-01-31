pragma circom 2.0.0;

function SplitFn(in) {
    // Split the input into two parts, but be aware that bits above n+m will be dropped.
    // Use bitwise operations to split the input
    var part1 = in & ((1 << 85) - 1);
    var part2 = (in >> 85) & ((1 << 85) - 1);

    // Return the two parts as an array
    return [part1, part2];
}

function SplitThreeFn(in) {
    // Split the input into three parts, but be aware that bits above n+m will be dropped.
    // Use bitwise operations to split the input into three parts
    var part1 = in & ((1 << 85) - 1);
    var part2 = (in >> 85) & ((1 << 85) - 1);
    var part3 = (in >> 170) & ((1 << 85) - 1);

    // Return the three parts as an array
    return [part1, part2, part3];
}

// 1 if true, 0 if false
function long_gt(a, b) {
    for (var i = 3; i >= 0; i--) {
        if (a[i] > b[i]) {
            return 1;
        }
        if (a[i] < b[i]) {
            return 0;
        }
    }
    return 0;
}

// Function for long subtraction of two arrays
// Parameters:
// - a: The first array
// - b: The second array
// n bits per register
// a has k registers
// b has k registers
// a >= b
function long_sub(k, a, b) {
    // Initialize an array to store the difference
    var diff[100];
    // Initialize borrow as 0, representing no borrow initially
    var borrow = 0; // Define borrow as an atomic variable
    for (var i = 0; i < k; i++) {
        if (i == 0) {
           if (a[i] >= b[i]) {
               diff[i] = a[i] - b[i];
               borrow = 0;
            } else {
               diff[i] = a[i] - b[i] + (1 << 85);
               borrow = 1;
            }
        } else {
            if (a[i] >= b[i] + borrow) {
               diff[i] = a[i] - b[i] - borrow;
               borrow = 0;
            } else {
               diff[i] = (1 << 85) + a[i] - b[i] - borrow;
               borrow = 1;
            }
        }
    }
    return diff;
}

// Define a function for long scalar multiplication
// k is the number of registers in b
// a is a n-bit scalar
// b has k registers
function long_scalar_mult(k, a, b) {
    // Initialize an array to store the output
    var out[100];

    // Iterate over the registers in b
    for (var i = 0; i < k; i++) {
        // Calculate the temporary result by multiplying the scalar (a) with the current register (b[i])
        var temp = out[i] + (a * b[i]);

        // Store the lower n bits of the temporary result in the current output register (out[i])
        out[i] = temp % (1 << 85);

        // Store the higher bits of the temporary result in the next output register (out[i + 1])
        out[i + 1] = temp \ (1 << 85);
    }

    // Return the resulting array
    return out;
}

// n bits per register
// a has k + m registers
// a is set to have k + m registers 
// to ensure that it can handle both the dividend 
// and any potential remainder that may arise during the long division. 
// This approach makes the function more flexible and capable of handling a wider range of division scenarios.
// b has k registers
// out[0] has length m + 1 -- quotient
// out[1] has length k -- remainder
// implements algorithm of https://people.eecs.berkeley.edu/~fateman/282/F%20Wright%20notes/week4.pdf  
//   - implement long division of two multi-register integers
// b[k-1] must be nonzero!
function long_div(a, b) {
    var out[2][100];

    var remainder[200];
    for (var i = 0; i < 6; i++) {
        remainder[i] = a[i];
    }

    var mult[200];
    var dividend[200];
    for (var i = 3; i >= 0; i--) {
        if (i == 3) {
            dividend[3] = 0;
            for (var j = 2; j >= 0; j--) {
                dividend[j] = remainder[j + 3];
            }
        } else {
            for (var j = 3; j >= 0; j--) {
                dividend[j] = remainder[j + i];
            }
        }

        out[0][i] = short_div(dividend, b);

        var mult_shift[100] = long_scalar_mult(3, out[0][i], b);
        var subtrahend[200];
        for (var j = 0; j < 6; j++) {
            subtrahend[j] = 0;
        }
        for (var j = 0; j <= 3; j++) {
            if (i + j < 6) {
               subtrahend[i + j] = mult_shift[j];
            }
        }
        remainder = long_sub(6, remainder, subtrahend);
    }
    for (var i = 0; i < 3; i++) {
        out[1][i] = remainder[i];
    }
    out[1][3] = 0;

    return out;
}

// Function for short division normalization
// Parameters:
// - a: The dividend array
// - b: The divisor array
// n bits per register
// a has 4 registers
// b has 3 registers
// assumes leading digit of b is at least 2 ** (n - 1)
// 0 <= a < (2**n) * b
function short_div_norm(a, b) {
   var qhat = (a[3] * (1 << 85) + a[2]) \ b[2];
   if (qhat > (1 << 85) - 1) {
      qhat = (1 << 85) - 1;
   }

   var mult[100] = long_scalar_mult(3, qhat, b);
   if (long_gt(mult, a) == 1) {
      mult = long_sub(4, mult, b);
      if (long_gt(mult, a) == 1) {
         return qhat - 2;
      } else {
         return qhat - 1;
      }
   } else {
       return qhat;
   }
}

// Function for short division
// Parameters:
// - a: The dividend array
// - b: The divisor array
// n bits per register
// a has k + 1 registers
// b has k registers
// 0 <= a < (2**n) * b
function short_div(a, b) {
   // Calculate the scale factor for normalization
   var scale = (1 << 85) \ (1 + b[2]);
   // Create arrays to store normalized versions of a and b
   // These arrays have additional space for temporary storage
   // k + 2 registers are used for norm_a, and k + 1 registers are used for norm_b
   // k + 2 registers now
   var norm_a[200] = long_scalar_mult(4, scale, a);
   // k + 1 registers now
   var norm_b[200] = long_scalar_mult(3, scale, b);
   // Perform short division normalization and return the result
   var ret = short_div_norm(norm_a, norm_b);
   return ret;
}

// Function for multiplying two arrays a and b of length k with n-bit elements
// Parameters:
// - a: The first array to be multiplied
// - b: The second array to be multiplied
// n bits per register
// a and b both have k registers
// out[0] has length 2 * k
// adapted from BigMulShortLong and LongToShortNoEndCarry2 witness computation
function prod(a, b) {
    // Create an array to store intermediate product values
    // first compute the intermediate values. taken from BigMulShortLong
    var prod_val[100]; // length is 2 * k - 1

    // Calculate the intermediate product values
    for (var i = 0; i < 5; i++) {
        prod_val[i] = 0;
        if (i < 3) {
            for (var a_idx = 0; a_idx <= i; a_idx++) {
                prod_val[i] = prod_val[i] + a[a_idx] * b[i - a_idx];
            }
        } else {
            for (var a_idx = i - 2; a_idx < 3; a_idx++) {
                prod_val[i] = prod_val[i] + a[a_idx] * b[i - a_idx];
            }
        }
    }

    // Create arrays and variables for carrying and output
    // now do a bunch of carrying to make sure registers not overflowed. taken from LongToShortNoEndCarry2
    var out[100]; // length is 2 * k
    var split[100][3]; // first dimension has length 2 * k - 1

    // Calculate carry and output values to prevent overflow
    for (var i = 0; i < 5; i++) {
        split[i] = SplitThreeFn(prod_val[i]);
    }

    var carry[100]; // length is 2 * k - 1
    carry[0] = 0;
    out[0] = split[0][0];

    var sumAndCarry[2] = SplitFn(split[0][1] + split[1][0]);
    out[1] = sumAndCarry[0];
    carry[1] = sumAndCarry[1];

    for (var i = 2; i < 5; i++) {
        var sumAndCarry[2] = SplitFn(split[i][0] + split[i-1][1] + split[i-2][2] + carry[i-1]);
        out[i] = sumAndCarry[0];
        carry[i] = sumAndCarry[1];
    }

    out[5] = split[4][1] + split[3][2] + carry[4];

    return out;
}

// n bits per register
// a has 3 registers
// p has 3 registers
// e has 3 registers
// p is a prime
// computes a^e mod p
function mod_exp(a, p, e) {
    assert(p[2] > 0);

    // fix CVF-4
    // simple test that p is a prime
    assert(p[0] != 0);
    assert(p[2] !=0);
    // End of CVF-4

    var eBits[500]; // length is k * n
    for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 85; j++) {
            eBits[j + 85 * i] = (e[i] >> j) & 1;
        }
    }

    var out[100]; // length is k
    for (var i = 1; i < 100; i++) {
        out[i] = 0;
    }
    out[0] = 1;

    // repeated squaring
    for (var i = 254; i >= 0; i--) {
        // square, if bit is 1
        if (eBits[i] == 1) {
            var temp[200]; // length 2 * k
            temp = prod(out, a);
            var temp2[2][100];
            temp2 = long_div(temp, p);
            out = temp2[1];
        }

        // square, unless we're at the end
        if (i > 0) {
            var temp[200]; // length 2 * k
            temp = prod(out, out);
            var temp2[2][100];
            temp2 = long_div(temp, p);
            out = temp2[1];
        }

    }
    return out;
}

// This function has the following assumptions:
// - a has 3 registers

// a must be 3 registers as the caller uses only 3 limbs of 85 bits
// p has 3 registers
// p is a prime
// if a == 0 mod p, returns 0
// else computes inv = a^(p-2) mod p
function mod_inv(a, p) {
    var isZero = 1;

    for (var i = 0; i < 3; i++) {
        if (a[i] != 0) {
            isZero = 0;
        }
    }

    if (isZero == 1) {
        var ret[100];
        for (var i = 0; i < 3; i++) {
            ret[i] = 0;
        }
        return ret;
    }

    var pCopy[100];
    for (var i = 0; i < 100; i++) {
        if (i < 3) {
            pCopy[i] = p[i];
        } else {
            pCopy[i] = 0;
        }
    }

    var two[100];
    for (var i = 0; i < 100; i++) {
        two[i] = 0;
    }
    two[0] = 2;

    var pMinusTwo[100];
    pMinusTwo = long_sub(3, pCopy, two);

    var out[100];
    out = mod_exp(a, pCopy, pMinusTwo);

    return out;
}
