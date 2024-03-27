pragma circom 2.0.0;

include "binsub.circom";
include "binadd.circom";
include "chunkedmul.circom";
include "../node_modules/circomlib/circuits/mux1.circom";
include "chunkedadd.circom";
include "chunkedsub.circom";
include "range.circom";

/*
                    ┌────────────┐
                    │            │
                    │            │
  ┌─────────┐       │   modulus  │        ┌─────────────────┐
  │ n wires ├──────▶│    25519   │───────▶│max(n, 255) wires│
  │(n < 255)│       │            │        │replicated input │
  └─────────┘       │            │        └─────────────────┘
                    └────────────┘

                            ┌───────────┐                                       
               ┌───────────▶│           ╠mod0═══╗                               
               │  ┌────────▶│           │.      ║                               
┌──────────┐   │  │         │   Mod2p   │.      ║                               
│          │   │  │         │           │.      ║                               
│          ├in0┘  │  ┌─────▶│           ╠mod254 ║                               
│          ├in1───┘  │      └───────────┘   ║   ║                               
│          │ .       │                      ║   ║                               
│          │ .       │                      ║   ║  ┌───────────┐    ┌─────────┐
│ n wires  ├in254────┘                      ║   ╚═▶│ a (n wire)│    │         │
│(n >= 255)│                                ╚═════▶│ b (n wire)│    │         │
│          │                                       │           ╠═══▶│  Mod2p  │
│          ├in255────┐                             │    Add    │    │         │
│          │ .       │                      ╔═════▶│           │    │         │
│          │ .       │                      ║   ╔═▶│ out (n+1) │    │         │
│          ├inN──┐   │      ┌───────────┐   ║   ║  └───────────┘    └─────────┘
│          │     │   └─────▶│ a (n wire)│   ║   ║                               
│          │     │          │ b (m wire)│   ║   ║                               
└──────────┘     └─────────▶│           │   ║   ║                               
┌──────────┐                │  Multiply │   ║   ║                               
│          ├const0─────────▶│           │   ║   ║                               
│   const  │ .      ┌──────▶│ out (m+n) │   ║   ║                               
│    19    │ .      │       └─╦──────╦──┘   ║   ║                               
│  5 wires ├const4──┘         ║  ..  ║      ║   ║                               
│          │                  ║      ║      ║   ║                               
└──────────┘                mult0 mult(m+n) ║   ║                               
                              ║      ║      ║   ║                               
                              ▼      ▼      ║   ║                               
                           ┌──────────────┐ ║   ║                               
                           │              ╠mod0 ║                               
                           │ Modulus25519 │.    ║                               
                           │  recursive   │.    ║                               
                           │   circuit    ╠mod254                               
                           └──────────────┘                              
*/
// Template for modulus operation with respect to 2^255 - 19

/* 
MM for audit:
Template ModulusWith25519:
Performs the modulus operation with respect to 2^255 - 19, a prime number used in cryptographic applications such as the Curve25519 for elliptic curve cryptography.

Parameters:
- n: The number of bits in the input signal. This parameter defines the size of the input number.

Input:
- in[n]: The input signal representing an n-bit number to be reduced modulo 2^255 - 19.

Output:
- out[255]: The output signal representing the result of the modulus operation. It's a 255-bit number, as the result of the operation is guaranteed to be less than 2^255 - 19.

Operation:
- For inputs with less than 255 bits, the output is simply the input itself, as any number smaller than 2^255 is inherently smaller than 2^255 - 19.
- For inputs of 255 bits or more, the algorithm performs a series of operations to ensure the result is within the correct range:
  - It first reduces the number modulo 2^255 to get a number less than 2^255.
  - Then, it calculates the quotient of the input divided by 2^255 and multiplies this quotient by 19, adding the result to the modulo 2^255 remainder.
  - This sum is then again reduced modulo 2^255 - 19 to ensure the result is within the correct range.

Constraints:
- The input signal bits must be constrained to binary values (0 or 1).
- The algorithm does not explicitly handle cases where the input is greater than (2^255 - 19) * 2^255, as such large numbers are typically not encountered in cryptographic applications where this modulus operation is used.
*/

template ModulusWith25519(n) {
  assert(n > 0);
  // Input signal representing an n-bit number
  signal input in[n];
  // Output signal representing the result of the modulus operation (255 bits)
  signal output out[255];

  var nineteen[5] = [1, 1, 0, 0, 1];
  var i;

  component mod2p;
  component mul;
  component mod;
  component adder;
  component mod2pfinal;

  if (n < 255) {
    /*
     * Easy case when the number is less than 255 bits.
     * In this case modulus over 2^255 - 19 would
     * result in the same number.
     */
    for (i = 0; i < n; i++) {
      out[i] <== in[i];
    }

    for (i = n; i < 255; i++) {
      out[i] <== 0;
    }
  } else {
    /*
     * Let p = 2^255 - 19 and assume there is a number a;
     * We want to calculate a % p, this can be broken down into this:
     * b = a % 2^255;
     * c = a \\ 2^255;
     *
     * a = b + (2^255 * c);
     *   = b + (p + 19) * c;
     *   = b + p * c + 19 * c;
     *
     * a % p = (b + p * c + 19 * c) % p;
     *       = (b % p + (19 * c) % p) % p
     */

    /*
     * Here we are trying to calculate b % p.
     */
    mod2p = ModulusAgainst2P();

    for (i = 0; i < 255; i++) {
      mod2p.in[i] <== in[i];
    }

    mod2p.in[255] <== 0;

    /*
     * Here we are trying to recursively calculate (19 * c) % p.
     */
    mul = BinMulFast(n-255, 5);

    for(i = 0; i < n-255; i++) {
      mul.in1[i] <== in[255+i];
    }

    for(i = 0; i < 5; i++) {
      mul.in2[i] <== nineteen[i];
    }

    mod = ModulusWith25519(n-255+5);

    for (i = 0; i < n-255+5; i++) {
      mod.in[i] <== mul.out[i];
    }

    /*
     * Add the result for b % p  and (19 * c) % p and take modulus over p.
     */
    adder = BinAdd(255);

    for (i = 0; i < 255; i++) {
      adder.in[0][i] <== mod2p.out[i];
      adder.in[1][i] <== mod.out[i];
    }

    mod2pfinal = ModulusAgainst2P();

    for (i = 0; i < 256; i++) {
      mod2pfinal.in[i] <== adder.out[i];
    }

    for (i = 0; i < 255; i++) {
      out[i] <== mod2pfinal.out[i];
    }
  }
}

/*
                              ╔══════════~s255══════════╗                 
                              ║                         ║                 
                              ║                         ║                 
                              ║                         ║                 
                              ║                         ▼                 
  ┌────────┐              ┌───╩────┐               ┌──────────┐           
  │        │              │        │               │          │           
  │        ╠═════p0══════▶│        ╠═════s0═══════▶│          │           
  │        │      ◦       │        │      ◦        │          ╠══out0════▶
  │        │      ◦       │   b    │      ◦        │          ╠══out1════▶
  │        ╠════p254═════▶│        ╠════s254══════▶│          │    ◦
  │2^255-19│    ══0══════▶│        │               │   Mux2   │    ◦
  │        │              │sub(a-b)│               │          │    ◦
  │        │    ┌────────▶│        │      ┌───────▶│          ╠═out254═══▶
  │        │    │      ◦  │        │      │    ◦   │          │           
  │        │    │      ◦  │   a    │      │    ◦   │          │           
  │        │    │ ┌──────▶│        │      │  ┌────▶│          │           
  │        │    │ │  ┌───▶│        │      │  │     │          │           
  └────────┘    │ │  │    └────────┘      │  │     └──────────┘           
                │ │  │                    │  │                            
                │ │  │                    │  │                            
in0─────────────┴─┼──┼────────────────────┘  │                            
                  │  │                       │                            
in254─────────────┴──┼───────────────────────┘                            
in255────────────────┘ 
*/

// Template for modulus operation with respect to 2^255 - 19

/*
MM for audit:
Template: ModulusAgainst2P
Performs a modulus operation specifically designed for reducing a 256-bit number modulo 2^255 - 19.

Inputs:
- in[256]: A 256-bit number to be reduced.

Outputs:
- out[255]: The result of the modulus operation, a 255-bit number.

Description:
- The input number is compared to 2^255 - 19. If it's smaller, the input is returned as is. 
- If the input is larger, the difference between the input and 2^255 - 19 is computed, and this difference is returned.
- This template is used for numbers that are already close to the 2^255 range, specifically for the final step in modulus reduction where the input is expected to be slightly above or below 2^255.

Constraints:
- Input bits must be binary.
*/

template ModulusAgainst2P() {
  // Input signal representing a 256-bit number
  signal input in[256];
  // Output signal representing the result of the modulus operation (255 bits)
  signal output out[255];

  /* Binary representation for 2^255 − 19 from LSB to MSB format */
  var p[255] = [1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
                1, 1, 1, 1, 1];
  var i;
  for (i = 0; i < 256; i++) {
    assert(in[i] == 0 || in[i] == 1);
  }

  component sub = BinSub(256);

  for (i = 0; i < 255; i++) {
    sub.in[0][i] <== in[i];
    sub.in[1][i] <== p[i];
  }

  sub.in[0][255] <== in[255];
  sub.in[1][255] <== 0;

  component mux = MultiMux1(255);

  for (i = 0; i < 255; i++) {
    mux.c[i][0] <== in[i];
    mux.c[i][1] <== sub.out[i];
  }

  mux.s <== 1 - sub.out[255];

  for (i = 0; i < 255; i++) {
    out[i] <== mux.out[i];
  }
}

// Template for modulus operation with respect to (2^252 - q)

/*
MM for audit:
Template: ModulusWith252c
A specialized template for modulus operations with respect to a different prime, related to 2^252.

Parameters:
- n: The bit-length of the input signal.

Inputs:
- in[n]: An n-bit number to be reduced modulo a prime related to 2^252.

Outputs:
- out[253]: The result of the modulus operation, constrained to 253 bits.

Description:
- Similar to ModulusWith25519, but tailored for a different modulus operation. 
- It involves multiplication by a constant and subtraction from another constant, followed by a modulus operation to ensure the result is within range.

Constraints:
- The input signal must be binary.
- The algorithm assumes n is positive.
*/

template ModulusWith252c(n) {
  // Input signal representing a variable-length binary number
  signal input in[n];
  assert(n > 0);
  // Output signal representing the result of the modulus operation (253 bits)
  signal output out[253];

  // a constant used in the modular arithmetic calculation
  // used in the multiplication operation (mul) to calculate (in % 2^252) * c where c is this constant
  var c[125] = [1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1, 1,
                1, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0,
                0, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1,
                1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1,
                0, 1, 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1,
                1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 0, 1];
  // constant used in modular arithmetic
  // used in the subtraction operation (sub) to calculate (in % 2^252) - q where q is this constant
  var q[253] = [1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1, 1,
                1, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0,
                0, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1,
                1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1,
                0, 1, 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1,
                1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1];
  var i;
  for (i = 0; i < n; i++) {
    assert(in[i] == 0 || in[i] == 1);
  }
  component mul;
  component mod;
  component sub;
  component adder;
  component mod2pfinal;

  if (n < 253) {
    for (i = 0; i < n; i++) {
      out[i] <== in[i];
    }

    for (i = n; i < 253; i++) {
      out[i] <== 0;
    }
  } else {
    mul = BinMulFast(n-252, 125);
    for(i = 0; i < n-252; i++) {
      mul.in1[i] <== in[252+i];
    }

    for(i = 0; i < 125; i++) {
      mul.in2[i] <== c[i];
    }

    mod = ModulusWith252c(n-252+125);
    for (i = 0; i < n-252+125; i++) {
      mod.in[i] <== mul.out[i];
    }

    sub = BinSub(253);
    for (i = 0; i < 253; i++) {
      sub.in[0][i] <== q[i];
      sub.in[1][i] <== mod.out[i];
    }

    adder = BinAdd(253);
    for (i = 0; i < 252; i++) {
      adder.in[0][i] <== in[i];
      adder.in[1][i] <== sub.out[i];
    }

    adder.in[0][252] <== 0;
    adder.in[1][252] <== sub.out[i];

    mod2pfinal = ModulusAgainst2Q();
    for (i = 0; i < 254; i++) {
      mod2pfinal.in[i] <== adder.out[i];
    }

    for (i = 0; i < 253; i++) {
      out[i] <== mod2pfinal.out[i];
    }
  }
}

// Template for modular reduction against a modulus q

/*
MM for audit:
Template: ModulusAgainst2Q
Performs modular reduction against a modulus q, for inputs just over the modulus size.

Inputs:
- in[254]: A 254-bit number to be reduced modulo q.

Outputs:
- out[253]: The reduced value modulo q, a 253-bit number.

Description:
- This template reduces an input number modulo q, where q is slightly less than 2^254.
- The reduction involves binary subtraction and conditional selection based on the subtraction result.

Constraints:
- Input bits must be binary.
*/

template ModulusAgainst2Q() {
  // Input: Binary array representing the value to be reduced
  signal input in[254];
  // Output: Reduced value modulo q
  signal output out[253];

  var i;
  for (i = 0; i < 254; i++) {
    assert(in[i] == 0 || in[i] == 1);
  }

  // Modulus q as a binary array
  var q[253] = [1, 0, 1, 1, 0, 1, 1, 1, 1, 1, 0, 0, 1, 0, 1, 1, 1, 0, 1, 0, 1, 1,
                1, 1, 0, 0, 1, 1, 1, 0, 1, 0, 0, 1, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0,
                0, 1, 1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1,
                1, 0, 1, 0, 1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 1, 1, 1, 1,
                0, 1, 0, 0, 0, 1, 0, 1, 0, 1, 1, 1, 1, 0, 1, 1, 1, 0, 0, 1, 1, 1,
                1, 1, 0, 1, 1, 1, 1, 0, 1, 1, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
                0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1];

  // Component for binary subtraction
  component sub = BinSub(254);
  for (i = 0; i < 253; i++) {
    sub.in[0][i] <== in[i];
    sub.in[1][i] <== q[i];
  }

  // Handle the last bit of the subtraction differently
  sub.in[0][253] <== in[253];
  sub.in[1][253] <== 0;

  // Component for multiplexing
  component mux = MultiMux1(253);
  for (i = 0; i < 253; i++) {
    mux.c[i][0] <== in[i];
    mux.c[i][1] <== sub.out[i];
  }

  // Calculate the sign for the multiplexing
  mux.s <== 1 - sub.out[253];
  // Output the reduced value modulo q
  for (i = 0; i < 253; i++) {
    out[i] <== mux.out[i];
  }

  // Note: The behavior for inputs larger than 2q should be clarified.
}

// Template for modulus operation with respect to 2^255 - 19 using chunked arithmetic.

/*
Template: ModulusWith25519Chunked51
Performs the modulus operation with respect to 2^255 - 19 using a chunked approach for better efficiency in large number operations.

Parameters:
- n: The number of chunks in the input signal.

Inputs:
- in[n]: The input number divided into 'n' chunks.

Outputs:
- out[3]: The result of the modulus operation, output in 3 chunks.

Description:
- This template is optimized for chunked arithmetic, where the input number is divided into chunks for more efficient processing.
- It follows a similar logic to ModulusWith25519 but operates on chunks rather than individual bits.

Constraints:
- The algorithm assumes n is positive and the input signal is divided appropriately into chunks.
*/

template ModulusWith25519Chunked51(n) {
  // Input signal representing 'n' chunks of the number
  signal input in[n];
  // Output signal representing the result of the modulus operation (3 chunks)
  signal output out[3];

  var i;
  var base=85;

  component mod2p;
  component mul;
  component mod;
  component adder;
  component mod2pfinal;

  if (n < 3) {
    for (i = 0; i < n; i++) {
      out[i] <== in[i];
    }

    for (i = n; i < 3; i++) {
      out[i] <== 0;
    }
  } else {
    mod2p = ModulusAgainst2PChunked51();
    for (i = 0; i < 3; i++) {
      mod2p.in[i] <== in[i];
    }

    mod2p.in[3] <== 0;

    mul = ChunkedMul(n-3, 1, base);
    for(i = 0; i < n-3; i++) {
      mul.in1[i] <== in[3+i];
    }

    mul.in2[0] <== 19;

    mod = ModulusWith25519Chunked51(n-3+1);
    for (i = 0; i < n-3+1; i++) {
      mod.in[i] <== mul.out[i];
    }

    adder = ChunkedAdd85(3);
    for (i = 0; i < 3; i++) {
      adder.a[i] <== mod2p.out[i];
      adder.b[i] <== mod.out[i];
    }

    mod2pfinal = ModulusAgainst2PChunked51();
    for (i = 0; i < 4; i++) {
      mod2pfinal.in[i] <== adder.out[i];
    }

    for (i = 0; i < 3; i++) {
      out[i] <== mod2pfinal.out[i];
    }
  }
}

// Template for modulus operation with respect to a chunked 255-bit prime (2^255 - 19).
// The input is divided into 4 chunks, and each chunk is compared to a corresponding chunk
// of the prime. The output represents the result of the modulus operation (3 chunks).

/*
MM for audit:
Template: ModulusAgainst2PChunked51
A variant of the modulus operation against 2^255 - 19, optimized for chunked inputs.

Inputs:
- in[4]: Four chunks representing the input number, expected to be close to the modulus size.

Outputs:
- out[3]: The reduced number, output in 3 chunks.

Description:
- Specifically designed for chunked arithmetic where the input is divided into 4 chunks.
- It reduces the input modulo 2^255 - 19 and outputs the result in 3 chunks.

Constraints:
- The input chunks must represent a number that is close to the modulus size, as the template is optimized for such cases.
*/

template ModulusAgainst2PChunked51() {
  // Input signal representing 4 chunks of the number
  signal input in[4];
  // Output signal representing the result of the modulus operation (3 chunks)
  signal output out[3];
  var i;

  // Chunked representation of the prime 'p' (2^255 - 19)
  var p[4] = [38685626227668133590597613, 38685626227668133590597631, 38685626227668133590597631, 0];
  var base = 85;

  // Validate the input chunks: each chunk should be less than the base
  component ltin[4];
  for (i = 0; i < 4; i++) {
    ltin[i] = IsInRange(base);
    ltin[i].in <== in[i];
    ltin[i].out === 1;
  }

  // Component for chunked subtraction
  component sub = ChunkedSub85(4);

  in[3] * (in[3] - 1) === 0;
  for (i = 0; i < 4; i++) {
    sub.a[i] <== in[i];
    sub.b[i] <== p[i];
  }

  component mux = MultiMux1(4);
  for (i = 0; i < 4; i++) {
    mux.c[i][0] <== in[i];
    mux.c[i][1] <== sub.out[i];
  }

  // Set the multiplexer selector based on underflow (1 for underflow, 0 otherwise)
  mux.s <== 1 - sub.underflow;

  // Output the reduced result (within the range [0, p-1])
  for (i = 0; i < 3; i++) {
    out[i] <== mux.out[i];
  }

  // Note: The behavior for inputs greater than 2p should be clarified.
}
