// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console2} from "forge-std/Test.sol";
import {BitcoinOracle} from "../src/BitcoinOracle.sol";
import "../src/Endian.sol";

contract BitcoinOracleTest is Test {
    BitcoinOracle public b;

    event NewBlockHeader(bytes32 indexed blockHash, uint256 indexed blockHeight, bytes header, bool latestUpdated);

    function setUp() public {
        bytes memory header =
            hex"00e0fa2c6a3e49a364a2fbdc904dffc7ad35868e5edfaa2c8cdc00000000000000000000b9711364ed6f7e2cd6145207d8a37314d0908f048a71dc7c7f8a480b9a057e91b314c164026105177f872aed";
        b = new BitcoinOracle(800352, header, true);
    }

    function test_Parse() public {
        bytes memory header =
            hex"00601d3455bb9fbd966b3ea2dc42d0c22722e4c0c1729fad17210100000000000000000055087fab0c8f3f89f8bcfd4df26c504d81b0a88e04907161838c0c53001af09135edbd64943805175e955e06";
        (
            int32 version,
            bytes32 blockHash,
            bytes32 prevBlock,
            bytes32 merkleRoot,
            uint32 timestamp,
            uint32 bits,
            uint32 nonce
        ) = b.parseHeader(header);
        assertEq(version, 0x341d6000);
        assertEq(blockHash, 0x00000000000000000002a7c4c1e48d76c5a37902165a270156b7a8d72728a054);
        assertEq(prevBlock, 0x000000000000000000012117ad9f72c1c0e42227c2d042dca23e6b96bd9fbb55);
        assertEq(merkleRoot, 0x91f01a00530c8c83617190048ea8b0814d506cf24dfdbcf8893f8f0cab7f0855);
        assertEq(timestamp, 1690168629);
        assertEq(bits, 386218132);
        assertEq(nonce, 106861918);
        assertEq(b.unparseHeader(version, prevBlock, merkleRoot, timestamp, bits, nonce), header);
    }

    function test_Submit() public {
        bytes memory header =
            hex"00e0ff2f51254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105172a6f1b63";
        (
            int32 version,
            bytes32 blockHash,
            bytes32 prevBlock,
            bytes32 merkleRoot,
            uint32 timestamp,
            uint32 bits,
            uint32 nonce
        ) = b.parseHeader(header);

        vm.expectEmit();
        emit NewBlockHeader(blockHash, 800353, header, true);
        b.submitHeader(header);

        assertEq(b.getBlockHeightByHash(b.firstBlockHash(), false), 800352);
        assertEq(b.getBlockHeightByHash(b.latestBlockHash(), false), 800353);

        assertFalse(b.isFinalizedByHash(blockHash));
        assertFalse(b.isFinalizedByHeight(800353));
        assertEq(b.getBlockHeaderByHash(blockHash, false), header);
        assertEq(b.getBlockVersionByHash(blockHash, false), version);
        assertEq(b.getBlockPrevBlockByHash(blockHash, false), prevBlock);
        assertEq(b.getBlockMerkleRootByHash(blockHash, false), merkleRoot);
        assertEq(b.getBlockTimestampByHash(blockHash, false), timestamp);
        assertEq(b.getBlockBitsByHash(blockHash, false), bits);
        assertEq(b.getBlockNonceByHash(blockHash, false), nonce);

        assertEq(b.getChainWorkSinceInitBlockByHash(b.firstBlockHash(), false), 224751818407962059928241);
        assertEq(b.getChainWorkSinceInitBlockByHash(blockHash, false), 224751818407962059928241 * 2);
    }

    function test_SubmitFail() public {
        bytes memory header =
            hex"00e0fa2c6a3e49a364a2fbdc904dffc7ad35868e5edfaa2c8cdc00000000000000000000b9711364ed6f7e2cd6145207d8a37314d0908f048a71dc7c7f8a480b9a057e91b314c164026105177f872aed";
        vm.expectRevert("Header already exists");
        b.submitHeader(header);

        bytes memory header2 = hex"00";
        vm.expectRevert("Invalid header length");
        b.submitHeader(header2);

        bytes memory header3 =
            hex"10e0ff2f51254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105172a6f1b63";
        vm.expectRevert("Invalid PoW");
        b.submitHeader(header3);

        bytes memory header4 =
            hex"00e0ff2f61254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105172a6f1b63";
        vm.expectRevert("Prev block not found");
        b.submitHeader(header4);

        bytes memory header5 =
            hex"00e0ff2f51254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105182a6f1b63";
        vm.expectRevert("Invalid bits");
        b.submitHeader(header5);
    }

    function test_BatchSubmit() public {
        bytes[] memory headers = new bytes[](8);
        headers[0] =
            hex"00e0ff2f51254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105172a6f1b63";
        headers[1] =
            hex"000020200b73ca6091dffd2ac689c645a76028f2cdfe7f85a4c10400000000000000000018350df9682946129c4bf3fa538078e2b5291a4c2ffab5e982bc7de6f2c12443261ac1640261051755519fd5";
        headers[2] =
            hex"0040873089a2a4088b46aed9998f7fb0c57896faeb12b99f4bf502000000000000000000141412bb64ad9083ebe846270bd77c4b9793306ee67b508eebddd7e82ed994c8f01bc1640261051715b67bd8";
        headers[3] =
            hex"00a093293a9dd6e490b7801e872be98f9cff8b7ffed5a53c003a03000000000000000000d8016c366d5ad99b96d1772f3bbc329e216fa18fab98d164e813bd6ee952e231a41ec1640261051731627451";
        headers[4] =
            hex"00e0a931e973d20b88b9d82a86ecc599d4e9071896c7d6d00718000000000000000000001ed29b50eb10cf261c81e94396b2460f002885ff7c9ba83f36f597dda9187f621221c164026105173e461d12";
        headers[5] =
            hex"00009134a1899ab7c86c1df82804b3a43cb4b79612c9a5aa33e800000000000000000000b2953a0c761739e17c9bcde07805f19e88d0531bfcf82cf6a48f50a0cd5626b48825c16402610517109de6c5";
        headers[6] =
            hex"04008020a2d2c95a946f6b56cb0c67459cb7547fb82a1246b8580400000000000000000038f9d859d436b190e3e97f4c792dd542f7413b961b5777dc6cd6b02874a70dbebf25c164026105174d0e495f";
        headers[7] =
            hex"000080207aff4efb07125ba5b30085510df37171f0ad1b70620004000000000000000000a653c423286daa56eb0abfc3e352ff57e0a0142e713cde2978c47f4526709c200a26c164026105171e3cbfde";
        b.batchSubmitHeader(headers);
        assertEq(b.getBlockHeightByHash(b.latestBlockHash(), false), 800360);
    }

    function test_Finalize() public {
        b.submitHeader(
            hex"00e0ff2f51254a74cf75a1aa360d3e6f4c03ba1a4f0e524f3cd7020000000000000000009327c0ee0cbc843eada0ca2729167827b21df64890ee631e66792d7405ca31529019c164026105172a6f1b63"
        );
        b.submitHeader(
            hex"000020200b73ca6091dffd2ac689c645a76028f2cdfe7f85a4c10400000000000000000018350df9682946129c4bf3fa538078e2b5291a4c2ffab5e982bc7de6f2c12443261ac1640261051755519fd5"
        );
        b.submitHeader(
            hex"0040873089a2a4088b46aed9998f7fb0c57896faeb12b99f4bf502000000000000000000141412bb64ad9083ebe846270bd77c4b9793306ee67b508eebddd7e82ed994c8f01bc1640261051715b67bd8"
        );
        b.submitHeader(
            hex"00a093293a9dd6e490b7801e872be98f9cff8b7ffed5a53c003a03000000000000000000d8016c366d5ad99b96d1772f3bbc329e216fa18fab98d164e813bd6ee952e231a41ec1640261051731627451"
        );
        b.submitHeader(
            hex"00e0a931e973d20b88b9d82a86ecc599d4e9071896c7d6d00718000000000000000000001ed29b50eb10cf261c81e94396b2460f002885ff7c9ba83f36f597dda9187f621221c164026105173e461d12"
        );
        b.submitHeader(
            hex"00009134a1899ab7c86c1df82804b3a43cb4b79612c9a5aa33e800000000000000000000b2953a0c761739e17c9bcde07805f19e88d0531bfcf82cf6a48f50a0cd5626b48825c16402610517109de6c5"
        );
        b.submitHeader(
            hex"04008020a2d2c95a946f6b56cb0c67459cb7547fb82a1246b8580400000000000000000038f9d859d436b190e3e97f4c792dd542f7413b961b5777dc6cd6b02874a70dbebf25c164026105174d0e495f"
        );
        b.submitHeader(
            hex"000080207aff4efb07125ba5b30085510df37171f0ad1b70620004000000000000000000a653c423286daa56eb0abfc3e352ff57e0a0142e713cde2978c47f4526709c200a26c164026105171e3cbfde"
        );

        assertTrue(b.isFinalizedByHeight(800352));
        assertTrue(b.isFinalizedByHeight(800353));
        assertTrue(b.isFinalizedByHeight(800354));
        assertTrue(b.isFinalizedByHeight(800355));
        assertFalse(b.isFinalizedByHeight(800356));
        assertFalse(b.isFinalizedByHeight(800357));
        assertFalse(b.isFinalizedByHeight(800358));
        assertFalse(b.isFinalizedByHeight(800359));
        assertFalse(b.isFinalizedByHeight(800360));

        assertTrue(b.isFinalizedByHash(b.getBlockHashByHeight(800352, false)));
        assertTrue(b.isFinalizedByHash(b.getBlockHashByHeight(800353, false)));
        assertTrue(b.isFinalizedByHash(b.getBlockHashByHeight(800354, false)));
        assertTrue(b.isFinalizedByHash(b.getBlockHashByHeight(800355, false)));
        assertFalse(b.isFinalizedByHash(b.getBlockHashByHeight(800356, false)));
        assertFalse(b.isFinalizedByHash(b.getBlockHashByHeight(800357, false)));
        assertFalse(b.isFinalizedByHash(b.getBlockHashByHeight(800358, false)));
        assertFalse(b.isFinalizedByHash(b.getBlockHashByHeight(800359, false)));
        assertFalse(b.isFinalizedByHash(b.getBlockHashByHeight(800360, false)));

        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800352, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800353, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800354, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800355, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800356, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800357, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800358, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800359, false)));
        assertTrue(b.isCanonicalByHash(b.getBlockHashByHeight(800360, false)));

        assertEq(b.getBlockHeightByHash(b.getBlockHashByHeight(800355, true), true), 800355);

        assertEq(
            b.getBlockHeaderByHash(b.getBlockHashByHeight(800355, true), true), b.getBlockHeaderByHeight(800355, true)
        );

        assertEq(
            b.getBlockVersionByHash(b.getBlockHashByHeight(800355, true), true), b.getBlockVersionByHeight(800355, true)
        );
        assertEq(
            b.getBlockPrevBlockByHash(b.getBlockHashByHeight(800355, true), true),
            b.getBlockPrevBlockByHeight(800355, true)
        );
        assertEq(
            b.getBlockMerkleRootByHash(b.getBlockHashByHeight(800355, true), true),
            b.getBlockMerkleRootByHeight(800355, true)
        );
        assertEq(
            b.getBlockTimestampByHash(b.getBlockHashByHeight(800355, true), true),
            b.getBlockTimestampByHeight(800355, true)
        );
        assertEq(b.getBlockBitsByHash(b.getBlockHashByHeight(800355, true), true), b.getBlockBitsByHeight(800355, true));
        assertEq(
            b.getBlockNonceByHash(b.getBlockHashByHeight(800355, true), true), b.getBlockNonceByHeight(800355, true)
        );
        assertEq(
            b.getChainWorkSinceInitBlockByHash(b.getBlockHashByHeight(800355, true), true),
            b.getChainWorkSinceInitBlockByHeight(800355, true)
        );

        assertEq(b.getBlockHeightByHash(b.getBlockHashByHeight(800355, false), false), 800355);

        assertEq(
            b.getBlockHeaderByHash(b.getBlockHashByHeight(800355, false), false),
            b.getBlockHeaderByHeight(800355, false)
        );

        assertEq(
            b.getBlockVersionByHash(b.getBlockHashByHeight(800355, false), false),
            b.getBlockVersionByHeight(800355, false)
        );
        assertEq(
            b.getBlockPrevBlockByHash(b.getBlockHashByHeight(800355, false), false),
            b.getBlockPrevBlockByHeight(800355, false)
        );
        assertEq(
            b.getBlockMerkleRootByHash(b.getBlockHashByHeight(800355, false), false),
            b.getBlockMerkleRootByHeight(800355, false)
        );
        assertEq(
            b.getBlockTimestampByHash(b.getBlockHashByHeight(800355, false), false),
            b.getBlockTimestampByHeight(800355, false)
        );
        assertEq(
            b.getBlockBitsByHash(b.getBlockHashByHeight(800355, false), false), b.getBlockBitsByHeight(800355, false)
        );
        assertEq(
            b.getBlockNonceByHash(b.getBlockHashByHeight(800355, false), false), b.getBlockNonceByHeight(800355, false)
        );
        assertEq(
            b.getChainWorkSinceInitBlockByHash(b.getBlockHashByHeight(800355, false), false),
            b.getChainWorkSinceInitBlockByHeight(800355, false)
        );

        vm.expectRevert("No enough confirmations");
        b.getBlockHashByHeight(800356, true);

        bytes32 t = b.getBlockHashByHeight(800356, false);
        vm.expectRevert("No enough confirmations");
        b.getBlockHeightByHash(t, true);

        vm.expectRevert("No enough confirmations");
        b.getBlockHeaderByHeight(800356, true);

        vm.expectRevert("No enough confirmations");
        b.getBlockVersionByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getBlockPrevBlockByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getBlockMerkleRootByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getBlockTimestampByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getBlockBitsByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getBlockNonceByHeight(800356, true);
        vm.expectRevert("No enough confirmations");
        b.getChainWorkSinceInitBlockByHeight(800356, true);

        assertEq(b.getBlockHeightByHash(b.getBlockHashByHeight(800356, false), false), 800356);

        assertEq(
            b.getBlockHeaderByHash(b.getBlockHashByHeight(800356, false), false),
            b.getBlockHeaderByHeight(800356, false)
        );

        assertEq(
            b.getBlockVersionByHash(b.getBlockHashByHeight(800356, false), false),
            b.getBlockVersionByHeight(800356, false)
        );
        assertEq(
            b.getBlockPrevBlockByHash(b.getBlockHashByHeight(800356, false), false),
            b.getBlockPrevBlockByHeight(800356, false)
        );
        assertEq(
            b.getBlockMerkleRootByHash(b.getBlockHashByHeight(800356, false), false),
            b.getBlockMerkleRootByHeight(800356, false)
        );
        assertEq(
            b.getBlockTimestampByHash(b.getBlockHashByHeight(800356, false), false),
            b.getBlockTimestampByHeight(800356, false)
        );
        assertEq(
            b.getBlockBitsByHash(b.getBlockHashByHeight(800356, false), false), b.getBlockBitsByHeight(800356, false)
        );
        assertEq(
            b.getBlockNonceByHash(b.getBlockHashByHeight(800356, false), false), b.getBlockNonceByHeight(800356, false)
        );
        assertEq(
            b.getChainWorkSinceInitBlockByHash(b.getBlockHashByHeight(800356, false), false),
            b.getChainWorkSinceInitBlockByHeight(800356, false)
        );
    }

    function test_BlockNotFound() public {
        vm.expectRevert("Block not found");
        b.isFinalizedByHash(bytes32(uint256(1)));
        vm.expectRevert("Block not found");
        b.isFinalizedByHeight(1);
        vm.expectRevert("Block not found");
        b.isCanonicalByHash(bytes32(uint256(1)));
        vm.expectRevert("Block not found");
        b.getBlockHashByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockHashByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockHeightByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockHeightByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockHeaderByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockHeaderByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockHeaderByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockHeaderByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getChainWorkSinceInitBlockByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getChainWorkSinceInitBlockByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getChainWorkSinceInitBlockByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getChainWorkSinceInitBlockByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockVersionByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockVersionByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockVersionByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockVersionByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockPrevBlockByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockPrevBlockByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockPrevBlockByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockPrevBlockByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockMerkleRootByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockMerkleRootByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockMerkleRootByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockMerkleRootByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockTimestampByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockTimestampByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockTimestampByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockTimestampByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockBitsByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockBitsByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockBitsByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockBitsByHash(bytes32(uint256(1)), false);
        vm.expectRevert("Block not found");
        b.getBlockNonceByHeight(1, true);
        vm.expectRevert("Block not found");
        b.getBlockNonceByHeight(1, false);
        vm.expectRevert("Block not found");
        b.getBlockNonceByHash(bytes32(uint256(1)), true);
        vm.expectRevert("Block not found");
        b.getBlockNonceByHash(bytes32(uint256(1)), false);
    }

    function test_SubmitPrev() public {
        bytes memory header =
            hex"00c0242aec1e429e7ebb70cae6f987250c9145e0236971b14db303000000000000000000b11290a96497569f421860a69f276cbc397a92ef2fc0215940ab32c54c17d5840014c164943805175b99be86";

        (
            int32 version,
            bytes32 blockHash,
            bytes32 prevBlock,
            bytes32 merkleRoot,
            uint32 timestamp,
            uint32 bits,
            uint32 nonce
        ) = b.parseHeader(header);

        vm.expectEmit();
        emit NewBlockHeader(blockHash, 800351, header, false);
        b.submitHeader(header);

        assertEq(b.getBlockHeightByHash(blockHash, false), 800351);
        assertEq(b.getBlockHashByHeight(800351, false), blockHash);
        assertEq(b.firstBlockHash(), blockHash);
        assertEq(b.getBlockHeightByHash(b.latestBlockHash(), false), 800352);

        assertEq(b.getBlockHeaderByHash(blockHash, false), header);
        assertEq(b.getBlockVersionByHash(blockHash, false), version);
        assertEq(b.getBlockPrevBlockByHash(blockHash, false), prevBlock);
        assertEq(b.getBlockMerkleRootByHash(blockHash, false), merkleRoot);
        assertEq(b.getBlockTimestampByHash(blockHash, false), timestamp);
        assertEq(b.getBlockBitsByHash(blockHash, false), bits);
        assertEq(b.getBlockNonceByHash(blockHash, false), nonce);

        assertEq(b.getChainWorkSinceInitBlockByHash(blockHash, false), 0);
        assertTrue(b.isCanonicalByHash(blockHash));

        bytes memory header2 =
            hex"0080712c00737305f0e8445fac2e33e8bfefafc6f61e9ab9cd8d040000000000000000000d2ce31f23f5ec6edde81bc933fc8f8e76bd7ee2e5530e72f3baa780c44b0202ba0fc1649438051706de66e8";
        (, bytes32 blockHash2,,,,,) = b.parseHeader(header2);
        vm.expectEmit();
        emit NewBlockHeader(blockHash2, 800350, header2, false);
        b.submitHeader(header2);
        assertEq(b.getBlockHeightByHash(blockHash2, false), 800350);
        assertEq(b.getBlockHashByHeight(800350, false), blockHash2);
        assertEq(b.firstBlockHash(), blockHash2);
        assertEq(b.getBlockHeightByHash(b.latestBlockHash(), false), 800352);
        assertEq(b.getChainWorkSinceInitBlockByHash(blockHash2, false), -231550258105073408054453);
        assertTrue(b.isCanonicalByHash(blockHash2));
    }

    function test_Validate() public {
        bytes memory header =
            hex"00601d3455bb9fbd966b3ea2dc42d0c22722e4c0c1729fad17210100000000000000000055087fab0c8f3f89f8bcfd4df26c504d81b0a88e04907161838c0c53001af09135edbd64943805175e955e06";
        BitcoinOracle bo = new BitcoinOracle(800352, header, true); // This block is actually 800000 but we fake it to make constructor happy

        // without witness
        bytes memory transactionData =
            hex"0200000001901c0995c38fdc07bbbb7b9b8c8608a9a25e56e46c1054b7908f4e03441e7a460700000000fffffffd012202000000000000225120ce9fb59cfa319f97af9e0dcd62439111618cec3e357979a57eb1c5ea52f9484300000000";

        bytes32[] memory proof = new bytes32[](12);
        proof[0] = 0x805d4abc396a53c01a7e7650acc044d2435e53b6228185ae098669f107bc5391;
        proof[1] = 0x9feae484010e39838cf90d83c55c60394f45fff28b2a06caf8d14bb656a0a893;
        proof[2] = 0x3498fe238af54245800415f44dd11e9256523644c20e99f4fc74b9babe432615;
        proof[3] = 0x2d26a6e24c3da38ba0020a1fa1385af0064f39942fab3d8c1837a6966143dde8;
        proof[4] = 0x881a1751b5678c82d25285ec0091b3b3b6df15a927745d5db0713d40f983aa99;
        proof[5] = 0xd1a47e053810c147d1d049e1db0b03d82d15d9271562e37334ff448d30ad9975;
        proof[6] = 0x9d60efcf4d53e6719f9b690cf88e73c6d165c03f5d3cd6690213fd8228b8a52f;
        proof[7] = 0x63fea59d17ff2ed9c1516f82f4f0c5412545b180244af238548c3889a2d70037;
        proof[8] = 0x1ea228e4e6d57315a2508da07568f36b9137187846a5e1288b02f98ad302bee8;
        proof[9] = 0x0389d8bd7f3332545ac2595165b823722f77eef94ea34c7aa0e1a4599c6168af;
        proof[10] = 0x93690aa5819ae83e42c1f8fe13373e12e7f0614f1b288cfedcb42d6141de58c8;
        proof[11] = 0xd71d69aba4537b5eefcdad448587d45e778c4999483f20f781a58ada0805d9f6;

        assertTrue(
            bo.validate(
                0,
                0x00000000000000000002a7c4c1e48d76c5a37902165a270156b7a8d72728a054,
                false,
                1337,
                transactionData,
                proof
            )
        );

        assertTrue(bo.validate(800352, bytes32(0), false, 1337, transactionData, proof));

        vm.expectRevert("blockHeight and blockHash cannot both be non-zero");
        bo.validate(
            800352,
            0x00000000000000000002a7c4c1e48d76c5a37902165a270156b7a8d72728a054,
            false,
            1337,
            transactionData,
            proof
        );

        vm.expectRevert("Block not found");
        bo.validate(1, bytes32(0), false, 1337, transactionData, proof);

        vm.expectRevert("Block not found");
        bo.validate(0, bytes32(uint256(1)), false, 1337, transactionData, proof);

        assertFalse(
            bo.validate(
                0,
                0x00000000000000000002a7c4c1e48d76c5a37902165a270156b7a8d72728a054,
                false,
                1338,
                transactionData,
                proof
            )
        );

        proof[11] = 0xd71d69aba4537b5eefcdad448587d45e778c4999483f20f781a58ada0805d9f7;
        assertFalse(
            bo.validate(
                0,
                0x00000000000000000002a7c4c1e48d76c5a37902165a270156b7a8d72728a054,
                false,
                1337,
                transactionData,
                proof
            )
        );
    }

    function test_BitsToTarget() public {
        assertEq(b.targetToBits(b.bitsToTarget(0x17053894)), 0x17053894);
        assertEq(b.targetToBits(b.bitsToTarget(0x17056102)), 0x17056102);
        assertEq(b.targetToBits(b.bitsToTarget(0x1d00ffff)), 0x1d00ffff);

        assertEq(b.targetToBits(b.bitsToTarget(0x1c7fffff)), 0x1c7fffff);
        assertEq(b.targetToBits(b.bitsToTarget(0x03123456)), 0x03123456);
        assertEq(b.targetToBits(b.bitsToTarget(0x02123400)), 0x02123400);
        assertEq(b.targetToBits(b.bitsToTarget(0x01120000)), 0x01120000);
        assertEq(b.targetToBits(b.bitsToTarget(0x01010000)), 0x01010000);
    }

    function calcHash(bytes memory header) private pure returns (bytes32) {
        return bytes32(Endian.reverse256(uint256(sha256(abi.encode(sha256(header))))));
    }

    function test_Reorg() public {
        bytes32 hash0;
        BitcoinOracle bo;
        {
            bytes memory header0 = b.unparseHeader(
                0,
                0x1337133713371337133713371337133713371337133713371337133713371337,
                bytes32(uint256(1)),
                1,
                0x1d00ffff,
                0
            );
            hash0 = calcHash(header0);
            bo = new BitcoinOracle(0, header0, false);
            assertEq(bo.latestBlockHash(), hash0);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
        }

        bytes32 hash1;
        {
            bytes memory header1 = b.unparseHeader(0, hash0, bytes32(uint256(1)), 1, 0x1d00ffff, 0);
            hash1 = calcHash(header1);
            vm.expectEmit();
            emit NewBlockHeader(hash1, 1, header1, true);
            bo.submitHeader(header1);
            assertEq(bo.latestBlockHash(), hash1);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertTrue(bo.isCanonicalByHash(hash1));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
            assertEq(bo.getBlockHashByHeight(1, false), hash1);
        }

        bytes32 hash1a;
        bytes memory header1a = b.unparseHeader(0, hash0, bytes32(uint256(1)), 1, 0x1d00ffff, 1);
        {
            hash1a = calcHash(header1a);
            vm.expectEmit();
            emit NewBlockHeader(hash1a, 1, header1a, false);
            bo.submitHeader(header1a);
            assertEq(bo.latestBlockHash(), hash1);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertTrue(bo.isCanonicalByHash(hash1));
            assertFalse(bo.isCanonicalByHash(hash1a));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
            assertEq(bo.getBlockHashByHeight(1, false), hash1);
        }

        bytes32 hash1a2;
        {
            bytes memory header1a2 = b.unparseHeader(0, hash1a, bytes32(uint256(1)), 1, 0x1d00ffff, 0);
            hash1a2 = calcHash(header1a2);
            vm.expectEmit();
            emit NewBlockHeader(hash1a2, 2, header1a2, true);
            bo.submitHeader(header1a2);
            assertEq(bo.latestBlockHash(), hash1a2);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertFalse(bo.isCanonicalByHash(hash1));
            assertTrue(bo.isCanonicalByHash(hash1a));
            assertTrue(bo.isCanonicalByHash(hash1a2));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
            assertEq(bo.getBlockHashByHeight(1, false), hash1a);
            assertEq(bo.getBlockHashByHeight(2, false), hash1a2);
        }

        bytes32 hash2;
        {
            bytes memory header2 = b.unparseHeader(0, hash1, bytes32(uint256(1)), 1, 0x1d00ffff, 0);
            hash2 = calcHash(header2);
            vm.expectEmit();
            emit NewBlockHeader(hash2, 2, header2, false);
            bo.submitHeader(header2);
            assertEq(bo.latestBlockHash(), hash1a2);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertFalse(bo.isCanonicalByHash(hash1));
            assertTrue(bo.isCanonicalByHash(hash1a));
            assertTrue(bo.isCanonicalByHash(hash1a2));
            assertFalse(bo.isCanonicalByHash(hash2));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
            assertEq(bo.getBlockHashByHeight(1, false), hash1a);
            assertEq(bo.getBlockHashByHeight(2, false), hash1a2);
        }

        bytes32 hash3;
        {
            bytes memory header3 = b.unparseHeader(0, hash2, bytes32(uint256(1)), 1, 0x1d00ffff, 0);
            hash3 = calcHash(header3);
            vm.expectEmit();
            emit NewBlockHeader(hash3, 3, header3, true);
            bo.submitHeader(header3);
            assertEq(bo.latestBlockHash(), hash3);
            assertTrue(bo.isCanonicalByHash(hash0));
            assertTrue(bo.isCanonicalByHash(hash1));
            assertFalse(bo.isCanonicalByHash(hash1a));
            assertFalse(bo.isCanonicalByHash(hash1a2));
            assertTrue(bo.isCanonicalByHash(hash2));
            assertTrue(bo.isCanonicalByHash(hash3));
            assertEq(bo.getBlockHashByHeight(0, false), hash0);
            assertEq(bo.getBlockHashByHeight(1, false), hash1);
            assertEq(bo.getBlockHashByHeight(2, false), hash2);
            assertEq(bo.getBlockHashByHeight(3, false), hash3);
        }

        vm.expectRevert("Block is not on the canonical chain");
        bo.getBlockHeaderByHash(hash1a, true);
        assertEq(bo.getBlockHeaderByHash(hash1a, false), header1a);
    }
}
