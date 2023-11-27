# Circom Ed25519

Curve operations and signature verification for Ed25519 digital signature scheme in circom

**WARNING:** This is a research project. It has not been audited and may contain bugs and security flaws. This implementation is NOT ready for production use.

The circuits follow the reference implementation from [IETF RFC8032](https://datatracker.ietf.org/doc/html/rfc8032#section-6)

## 1. Installing dependencies
- `npm install -g snarkjs`
- Install Rust: `curl --proto '=https' --tlsv1.2 https://sh.rustup.rs -sSf | sh`
- Clone and install circom - [circom docs](https://docs.circom.io/getting-started/installation/)
- If you want to build the `verify` circuit, you'll need to download a Powers of Tau file with `2^22` constraints and copy it into the `circuits` subdirectory of the project, with the name `pot22_final.ptau`. You can download Powers of Tau files from the Hermez trusted setup from [this repository](https://github.com/iden3/snarkjs#7-prepare-phase-2)

## 2. Run the project

### 2.1. Clone code and install dependencies

```bash=
git clone this-project-code
```

```bash=
cd /path/to/this/project/folder/
```

Run command to install package dependencies

```bash=
npm install
```

### 2.2. Compile circuits

Enter the `circuits` directory, we can compile the circuit with the following command:

```bash=
circom batchverify.circom --r1cs --wasm --sym --c
```

With these options we generate three types of files:

- `--r1cs`: it generates the file `batchverify.r1cs` that contains the [R1CS constraint system](https://docs.circom.io/background/background#rank-1-constraint-system) of the circuit in binary format.
- `--wasm`: it generates the directory `batchverify_js` that contains the Wasm code (batchverify.wasm) and other files needed to generate the [witness](https://docs.circom.io/background/background#witness).
- `--sym` : it generates the file batchverify.sym , a symbols file required for debugging or for printing the constraint system in an annotated mode.
- `--c` : it generates the directory batchverify_cpp that contains several files (batchverify.cpp, batchverify.dat, and other common files for every compiled program like main.cpp, MakeFile, etc) needed to compile the C code to generate the witness.

`Notice`: If you encounter `JavaScript Heap Out of Memory Error` during operation, please refer to the [documentation](https://www.makeuseof.com/javascript-heap-out-of-memory-error-fix/) to solve it.

### 2.3. Computing the witness

Enter in the directory `batchverify_js`, add the input in a file `batchinput.json` (Simply copy the `batchinput.json` in the root directory of the project) and execute:

```bash=
node generate_witness.js batchverify.wasm batchinput.json witness.wtns
```

### 2.4. Proving circuits

#### 2.4.1. Powers of Tau

First, re-enter the `circuits` directory, we start a new "powers of tau" ceremony:

```bash=
snarkjs powersoftau new bn128 23 pot23_0000.ptau -v
```

Then, we contribute to the ceremony:

```bash=
snarkjs powersoftau contribute pot23_0000.ptau pot23_0001.ptau --name="First contribution" -v
```

Now, we have the contributions to the powers of tau in the file `pot23_0001.ptau` and we can proceed with the `Phase 2`.