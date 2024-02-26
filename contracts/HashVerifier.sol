// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.7.0 <0.9.0;

contract HashVerifier {

    // 1 msg -> 3512 gas
    // 32 msgs -> 20085 gas
    // this requires the input format to be in bytes packed together
    // first, take the last 32 bytes of each signature, reverse its order, LSB to MSB
    // denote them as sig1_rev, ... sig32_rev
    // msg1, ... msg32, pubKey1, ... pubKey32, sig1_rev, ... sig32_rev
    function genInputHash(
        bytes calldata input
    ) external pure returns (uint128[2] memory hashes) {
        bytes32 sha256Result = getHash(input);

        (bytes16 firstPart, bytes16 secondPart) = splitBytes32ToBytes16(sha256Result);
        hashes[0] = uint128(firstPart);
        hashes[1] = uint128(secondPart);
    }

    function getHash(bytes memory data) public pure returns (bytes32) {
        return sha256(data);
    }

    // split bytes32 to 2 bytes16 -> (965 gas)
    function splitBytes32ToBytes16(bytes32 _bytes32) public
        pure
        returns (bytes16, bytes16) {
        bytes16[2] memory y = [bytes16(0), 0];
        assembly {
            mstore(y, _bytes32)
            mstore(add(y, 16), _bytes32)
        }
        return (y[0], y[1]);
    }
    
}
