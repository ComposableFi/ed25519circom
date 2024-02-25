// SPDX-License-Identifier: GPL-3.0
pragma solidity >=0.7.0 <0.9.0;

contract HashVerifier {

    // 1 msg -> 3512 gas
    // 32 msgs -> 20085 gas
    // this requires the input format to be in bytes packed together
    // msg1, ... msg32, pubKey1, ... pubKey32, sig1, ... sig32
    function genInputHash(
        bytes calldata input
    ) external pure returns (uint128[2] memory hashes) {
        bytes32 sha256Result = getHash(input);

        (bytes16 firstPart, bytes16 secondPart) = splitBytes32ToBytes16(sha256Result);
        hashes[0] = uint128(firstPart);
        hashes[1] = uint128(secondPart);
    }

    // msgs: [["0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61","0x61"]]
    // public keys: [["0x96","0xaf","0xdd","0x5f","0xdd","0x2e","0xba","0x0d","0xf0","0x69","0x5c","0xfc","0x5c","0x16","0x4e","0xc6","0xe2","0xc7","0x13","0xa1","0x6b","0x78","0x6a","0xef","0x36","0x66","0x2b","0x2b","0x4f","0x47","0xfb","0xa9"]]
    // sigs - 32 bytes: [["0x02","0x53","0xb6","0x8d","0xa4","0x40","0xf7","0x1e","0x86","0xa6","0x39","0x2a","0xe8","0x7b","0x8c","0x2d","0x11","0xfe","0x39","0x07","0xfa","0x14","0x70","0x58","0x51","0xe0","0x44","0xd8","0x65","0x2a","0xda","0xf8"]]
    // hash: 86ff8353fe816418df9a4fc93acc9805159b63a84b8fe2c32e94811b91a319b3
    // hash1: 179443250784466291687985337691330615301, hash2: 28720615216823518509285306307405093299
    // 1 msg -> 209766 gas due to repetitive abi.encodePacked
    // impractice due to the high gas cost
    // delete this function for production
    function genInputHashFromArr(
        bytes1[112][] calldata _msgs,
        bytes1[32][] calldata _publicKeys,
        bytes1[32][] calldata _sigs // reverse the last 32 bytes of each signatures
    ) external pure returns (uint128[2] memory hashes) {
        // length of messages
        uint256 msgsLen = _msgs.length;
        // length of public keys
        uint256 publicKeysLen = _publicKeys.length;
        // length of signatures
        uint256 sigsLen = _sigs.length;

        bytes memory sha256Input;

        // handle msgs
        for (uint256 i = 0; i < msgsLen; i++) {
            for (uint256 j = 0; j < 112; j++) {
                sha256Input = abi.encodePacked(sha256Input, _msgs[i][j]);
            }
        }

        // handle public keys
        for (uint256 i = 0; i < publicKeysLen; i++) {
            for (uint256 j = 0; j < 32; j++) {
                sha256Input = abi.encodePacked(sha256Input, _publicKeys[i][j]);
            }
        }

        // handle S
        for (uint256 i = 0; i < sigsLen; i++) {
            for (uint256 j = 0; j < 32; j++) {
                sha256Input = abi.encodePacked(sha256Input, _sigs[i][j]);
            }
        }

        bytes32 sha256Result = getHash(sha256Input);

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
