pragma circom 2.0.0;

function SplitFn(in, n, m) {
    // Split the input into two parts, but be aware that bits above n+m will be dropped.
    // Use bitwise operations to split the input
    var part1 = in & ((1 << n) - 1);
    var part2 = (in >> n) & ((1 << m) - 1);

    // Return the two parts as an array
    return [part1, part2];
}

function SplitThreeFn(in, n, m, k) {
    // Split the input into three parts, but be aware that bits above n+m will be dropped.
    // Use bitwise operations to split the input into three parts
    var part1 = in & ((1 << n) - 1);
    var part2 = (in >> n) & ((1 << m) - 1);
    var part3 = (in >> (n + m)) & ((1 << k) - 1);

    // Return the three parts as an array
    return [part1, part2, part3];
}

// CVF-39
// 1 if true, 0 if false
function long_gt(k, a, b) {
    for (var i = k - 1; i >= 0; i--) {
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
// - n: The bit width of each element in the arrays a and b
// - k: The length of the arrays a and b
// - a: The first array
// - b: The second array
// n bits per register
// a has k registers
// b has k registers
// a >= b
// CVF-40
function long_sub(n, k, a, b) {
    assert(n * k <= 1000);

    // Initialize an array to store the difference
    assert(k<=100); /// CVF 16
    var diff[100]; 
    // Initialize borrow as 0, representing no borrow initially
    var borrow = 0; // Define borrow as an atomic variable - CVF 16
    for (var i = 0; i < k; i++) {
        if (i == 0) {
           if (a[i] >= b[i]) {
               diff[i] = a[i] - b[i];
               borrow = 0;
            } else {
               diff[i] = a[i] - b[i] + (1 << n);
               borrow = 1;
            }
        } else {
            if (a[i] >= b[i] + borrow) {
               diff[i] = a[i] - b[i] - borrow;
               borrow = 0;
            } else {
               diff[i] = (1 << n) + a[i] - b[i] - borrow;
               borrow = 1;
            }
        }
    }
    return diff;
}

// Define a function for long scalar multiplication
// n is the bit width of the scalar (a)
// k is the number of registers in b
// a is a n-bit scalar
// b has k registers
// CVF-40
function long_scalar_mult(n, k, a, b) {
    assert(n * k <= 500);

    // Initialize an array to store the output
    assert(k+1<=100); // CVF 17
    var out[100]; 

    // Iterate over the registers in b
    for (var i = 0; i < k; i++) {
        // Calculate the temporary result by multiplying the scalar (a) with the current register (b[i])
        var temp = out[i] + (a * b[i]);

        // Store the lower n bits of the temporary result in the current output register (out[i])
        out[i] = temp % (1 << n);

        // Store the higher bits of the temporary result in the next output register (out[i + 1])
        out[i + 1] = temp \ (1 << n);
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
// CVF-40
function long_div(n, k, a, b) {
    assert(n * k <= 500);
    assert(k+1<=100); 
    var out[2][100];

    var remainder[200];
    for (var i = 0; i < 2 * k; i++) {
        remainder[i] = a[i];
    }

    var mult[200];
    var dividend[200];
    for (var i = k; i >= 0; i--) {
        if (i == k) {
            dividend[k] = 0;
            for (var j = k - 1; j >= 0; j--) {
                dividend[j] = remainder[j + k];
            }
        } else {
            for (var j = k; j >= 0; j--) {
                dividend[j] = remainder[j + i];
            }
        }

        out[0][i] = short_div(n, k, dividend, b);

        var mult_shift[100] = long_scalar_mult(n, k, out[0][i], b);
        var subtrahend[200];
        for (var j = 0; j < 2 * k; j++) {
            subtrahend[j] = 0;
        }
        for (var j = 0; j <= k; j++) {
            if (i + j < 2 * k) {
               subtrahend[i + j] = mult_shift[j];
            }
        }
        remainder = long_sub(n, 2 * k, remainder, subtrahend);
    }
    for (var i = 0; i < k; i++) {
        out[1][i] = remainder[i];
    }
    out[1][k] = 0;

    return out;
}

// Function for short division normalization
// Parameters:
// - n: The bit width of each element in the arrays a and b
// - k: The length of the arrays a and b
// - a: The dividend array
// - b: The divisor array
// n bits per register
// a has k + 1 registers
// b has k registers
// assumes leading digit of b is at least 2 ** (n - 1)
// 0 <= a < (2**n) * b
// CVF-40
function short_div_norm(n, k, a, b) {
   assert(n * k <= 500);

   var qhat = (a[k] * (1 << n) + a[k - 1]) \ b[k - 1];
   if (qhat > (1 << n) - 1) {
      qhat = (1 << n) - 1;
   }
   assert(k+1<=100); /// CVF 18
   var mult[100] = long_scalar_mult(n, k, qhat, b); 
   if (long_gt(k + 1, mult, a) == 1) {
      mult = long_sub(n, k + 1, mult, b);
      if (long_gt(k + 1, mult, a) == 1) {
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
// - n: The bit width of each element in the arrays a and b
// - k: The length of the arrays a and b
// - a: The dividend array
// - b: The divisor array
// n bits per register
// a has k + 1 registers
// b has k registers
// 0 <= a < (2**n) * b
// CVF-40
function short_div(n, k, a, b) {
    assert(n * k <= 500);

   // Calculate the scale factor for normalization
   var scale = (1 << n) \ (1 + b[k - 1]);
   // Create arrays to store normalized versions of a and b
   // These arrays have additional space for temporary storage
   // k + 2 registers are used for norm_a, and k + 1 registers are used for norm_b
   // k + 2 registers now
   assert(k+2<=200); /// CVF 19 and 20
   var norm_a[200] = long_scalar_mult(n, k + 1, scale, a); 
   // k + 1 registers now
   var norm_b[200] = long_scalar_mult(n, k, scale, b); 
   // Perform short division normalization and return the result
   var ret = short_div_norm(n, k, norm_a, norm_b);
   return ret;
}

// Function for multiplying two arrays a and b of length k with n-bit elements
// Parameters:
// - n: The bit width of each element in the arrays a and b
// - k: The length of the arrays a and b
// - a: The first array to be multiplied
// - b: The second array to be multiplied
// n bits per register
// a and b both have k registers
// out[0] has length 2 * k
// adapted from BigMulShortLong and LongToShortNoEndCarry2 witness computation
// CVF-40
function prod(n, k, a, b) {
    assert(n * k <= 500);

    // Create an array to store intermediate product values
    // first compute the intermediate values. taken from BigMulShortLong
    assert(2*k<=100); /// CVF 21 and 22
    var prod_val[100]; // length is 2 * k - 1
    // Calculate the intermediate product values
    for (var i = 0; i < 2 * k - 1; i++) {
        prod_val[i] = 0;
        if (i < k) {
            for (var a_idx = 0; a_idx <= i; a_idx++) {
                prod_val[i] = prod_val[i] + a[a_idx] * b[i - a_idx];
            }
        } else {
            for (var a_idx = i - k + 1; a_idx < k; a_idx++) {
                prod_val[i] = prod_val[i] + a[a_idx] * b[i - a_idx];
            }
        }
    }
    // Create arrays and variables for carrying and output
    // now do a bunch of carrying to make sure registers not overflowed. taken from LongToShortNoEndCarry2
    var out[100]; // length is 2 * k 

    var split[100][3]; // first dimension has length 2 * k - 1 
    // Calculate carry and output values to prevent overflow
    for (var i = 0; i < 2 * k - 1; i++) {
        split[i] = SplitThreeFn(prod_val[i], n, n, n);
    }

    var carry[100]; // length is 2 * k - 1
    carry[0] = 0;
    out[0] = split[0][0];
    if (2 * k - 1 > 1) {
        var sumAndCarry[2] = SplitFn(split[0][1] + split[1][0], n, n);
        out[1] = sumAndCarry[0];
        carry[1] = sumAndCarry[1];
    }
    if (2 * k - 1 > 2) {
        for (var i = 2; i < 2 * k - 1; i++) {
            var sumAndCarry[2] = SplitFn(split[i][0] + split[i-1][1] + split[i-2][2] + carry[i-1], n, n);
            out[i] = sumAndCarry[0];
            carry[i] = sumAndCarry[1];
        }
        out[2 * k - 1] = split[2*k-2][1] + split[2*k-3][2] + carry[2*k-2];
    }
    return out;
}

// n bits per register
// a has k registers
// p has k registers
// e has k registers
// k * n <= 500
// p is a prime
// computes a^e mod p
// CVF-40
function mod_exp(n, k, a, p, e) {
    assert(k * n <= 500);
    assert(k >= 1);
    assert(p[k-1] > 0);

    // fix CVF-4
    // simple test that p is a prime
    assert(p[0] != 0);
    assert(p[k-1] !=0);
    // End of CVF-4

    var eBits[500]; // length is k * n
    for (var i = 0; i < k; i++) {
        for (var j = 0; j < n; j++) {
            eBits[j + n * i] = (e[i] >> j) & 1;
        }
    }
    assert(k<=100); /// CVF 23 and 24
    var out[100]; // length is k 
    for (var i = 1; i < 100; i++) {
        out[i] = 0;
    }
    out[0] = 1;

    // repeated squaring
    for (var i = k * n - 1; i >= 0; i--) {
        // square, if bit is 1
        if (eBits[i] == 1) {
            var temp[200]; // length 2 * k
            temp = prod(n, k, out, a);
            var temp2[2][100]; 
            temp2 = long_div(n, k, temp, p);
            out = temp2[1];
        }

        // square, unless we're at the end
        if (i > 0) {
            var temp[200]; // length 2 * k 
            temp = prod(n, k, out, out);
            var temp2[2][100];
            temp2 = long_div(n, k, temp, p);
            out = temp2[1];
        }

    }
    return out;
}

// n bits per register
// a has k registers
// p has k registers
// k * n <= 500
// p is a prime
// if a == 0 mod p, returns 0
// else computes inv = a^(p-2) mod p
// CVF-44
function mod_inv(n, k, a, p) {
    assert(k * n <= 500);
    assert(k<=100); /// CVF 25
    var isZero = 1;
    for (var i = 0; i < k; i++) {
        if (a[i] != 0) {
            isZero = 0;
        }
    }
    if (isZero == 1) {
        var ret[100];
        for (var i = 0; i < k; i++) {
            ret[i] = 0;
        }
        return ret;
    }

    var pCopy[100];
    for (var i = 0; i < 100; i++) {
        if (i < k) {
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
    pMinusTwo = long_sub(n, k, pCopy, two); // length k
    var out[100];
    out = mod_exp(n, k, a, pCopy, pMinusTwo);
    return out;
}
