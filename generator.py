import json, os
print(os.getcwd())
fproof = open('generated/proof.json')
proof = json.load(fproof)
fpublic = open('generated/public.json')
public = json.load(fpublic)
fproof.close()
fpublic.close()

output = f"""// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {{Test, console2}} from "forge-std/Test.sol";
import {{Groth16Verifier}} from "../src/batchverifier.sol";

contract CounterTest is Test {{
    Groth16Verifier public verifier;

    function VerifierTest() public {{
        uint256[2] memory pa;
        uint256[2][2] memory pb;
        uint256[2] memory pc;
        uint256[{len(public)}] memory input;
"""

for i in range(2):
    output += f"        pa[{i}] = {proof['pi_a'][i]};\n"
    for j in range(2):
        output += f"        pb[{i}][{j}] = {proof['pi_b'][i][j]};\n"
    output += f"        pc[{i}] = {proof['pi_c'][i]};\n"

for i in range(len(public)):
    output += f"        input[{i}] = {public[i]};\n"
output += """    
        require(verifier.verifyProof(pa,pb,pc,input),"Invalid proof");
    }
}"""



out = open('forgeTest/test/batchverifier.t.sol', 'w')
out.write(output)
