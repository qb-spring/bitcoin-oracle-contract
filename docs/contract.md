## Contract Interfaces

### Constructor

#### Description

Initializes a new instance of the Bitcoin Oracle contract with a genesis block header and its corresponding block height. This sets up the first known block and the base level of chainwork, establishing a foundation for further block submissions and validations.

#### Parameters

- `uint256 _initBlockHeight`: The height of the first (genesis) block within the Oracle's framework.
- `bytes memory _initHeader`: The raw 80-byte header of the initial block.

#### Notes

- The `_initBlockHeight` must correspond to the start of a difficulty adjustment interval (i.e., it should be a multiple of the `difficultyAdjustmentInterval`, typically 2016).
- The contract performs an internal check to ensure that the initial block's height is correctly aligned with the difficulty adjustment period.
- The provided `_initHeader` will be parsed, and its details will be stored as the first block, affecting the chainwork and starting the Oracle's history.
- Upon successful deployment, the constructor emits a `NewBlockHeader` event containing the initial block's details.

---

### `submitHeader`

#### Description

Submits a new Bitcoin block header to the Oracle. This function includes validity checks for the header length and content, ensuring that only new, well-formed headers are added to the storage.

#### Parameters

- `bytes calldata header`: The raw Bitcoin block header, which is expected to be exactly 80 bytes long.

#### Notes

- Headers must not already exist in the contract storage.
- Re-organizing the chain of headers can occur by calling this function if the new header denotes more cumulative work.
- Upon successful submission, the contract emits a `NewBlockHeader` event containing the new block's details.

---

### `batchSubmitHeader`

#### Description

Facilitates the submission of multiple block headers at once. This is more gas-efficient when submitting a series of headers because it reduces the transaction overhead.

#### Parameters

- `bytes[] calldata headers`: An array of block header data.

#### Notes

- All headers within the batch are subjected to the same checks as individual submissions.
- Fails entirely if any header in the batch is invalid.

---

### `validate`

#### Description

Validates that a specific transaction is included in a block at a given blockHash or blockHeight with an accompanying proof.

#### Parameters

- `uint256 blockHeight`: The height of the block in which the transaction is expected to be included. It can be zero, in which case the block hash is used to find the corresponding block height.
- `bytes32 blockHash`: The hash of the block. It can be zero, in which case the block height is used to find the corresponding block hash.
- `bool requireSafe`: If `true`, ensures the block has a sufficient number of confirmations.
- `uint256 transactionIndex`: The index of the transaction within the block, starts with 0.
- `bytes calldata transactionData`: The raw transaction data.
- `bytes32[] calldata proof`: The Merkle proof that should demonstrate the transaction is included in the block.

#### Return value

- `bool`: `true` if the transaction is included in the block, `false` otherwise.

#### Notes

- Either `blockHash` or `blockHeight` must be provided, not both.

---

### `latestBlockHash`

#### Description

Holds the hash of the latest block known to be on the canonical chain within the Oracle's framework.

---

### `firstBlockHash`

#### Description

Stores the hash of the first block that was submitted to and recognized by the Oracle.

---

### `initBlockHeight`

#### Description

Represents the initial block height submitted when this contract was created. Forking below this height will not be accepted, ensuring the integrity of the chainwork from a trusted starting height.

---

### `isFinalizedByHeight`

#### Description

Checks whether a block at a given height is considered finalized, which means it is confirmed and recognized by the contract as immutable.

#### Parameters

- `uint256 height`: The height of the block to check for finality.

#### Notes

- Finality is based on the number of confirmations set by `minConfirmations`.

---

### `isFinalizedByHash`

#### Description

Ascertains if a block identified by its hash is finalized within the context of the Oracle's state.

#### Parameters

- `bytes32 blockHash`: The hash of the block being checked.

#### Notes

- Functions similarly to `isFinalizedByHeight` but uses block hash instead.

---

### `getBlockHashByHeight`

#### Description

Retrieves the hash of a block at a specific height from the Oracle, with an option to require a safety check for confirmations.

#### Parameters

- `uint256 height`: The height of the block whose hash is to be retrieved.
- `bool requireSafe`: If set to `true`, the function checks if the block is confirmed.

#### Notes

- A safety check helps to assure that returned data represents a settled state on the Bitcoin blockchain.

---

### `getBlockHeaderByHeight`

#### Description

Fetches the raw block header information for a given block height, subject to safety checks as per the `requireSafe` parameter.

#### Parameters

- `uint256 height`: The block height associated with the header data you want to retrieve.
- `bool requireSafe`: If `true`, only returns data for blocks that have passed the required confirmation threshold.

#### Notes

- Returns a binary-encoded block header corresponding to the requested block.

---

**Additional Interface Notes:**

- For methods `getBlockHeaderByHash`, `getBlockHeaderStructByHash`, `getBlockHeaderStructByHeight`, and others following a similar naming convention, the functionality and parameters are akin to the ones detailed above.
- The `...ByHash` methods rely on the hash of a block to retrieve or validate data, whereas the `...ByHeight` methods utilize the block's height within the Bitcoin blockchain for similar operations.

---

**General Notes:**

- Most of these functions throw errors if the referenced block does not exist or fails safety checks.
- Users should handle potential exceptions appropriately when interacting with these functions, especially in automated scripts or dApps.
