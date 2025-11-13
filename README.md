# Bitcoin Oracle

## Introduction

The Bitcoin Oracle contracts act as a bridge between the Bitcoin blockchain and EVM blockchains (such as Ethereum and BNB Chain), allowing EVM smart contracts to interact with Bitcoin block headers. It provides on-chain verification of Bitcoin transactions without relying on external oracles, which enhances trust and decentralization.

## Features

- **Block Header Verification**: The contract allows submission and storage of Bitcoin block headers, enabling on-chain verification mechanisms.

- **Proof of Work Validation**: It implements direct validation of Bitcoin's Proof of Work, facilitating trustless cross-chain interactions by allowing Ethereum contracts to verify Bitcoin block validity independently.

- **Transaction Confirmation through Merkle Proofs**: The smart contract can verify whether a particular transaction is included in a block by using its Merkle root. Users can supply a transaction along with a Merkle proof to assert its inclusion.

- **Chain Reorganization Handling**: In the event of a Bitcoin chain reorg, the contract can update its storage of block headers to reflect the most work version of the blockchain, ensuring that it tracks the canonical chain.

- **Batch Header Processing**: Users can submit multiple headers at once, allowing for more efficient updates when several blocks need to be added to the contract’s storage.

- **Finality Checks**: Blocks can be queried for finality status, with the contract enforcing a minimum number of confirmations before a block can be considered final.

- **Canonical Chain Verification**: Each block header stored includes a flag indicating whether it belongs to the main (canonical) chain, providing critical information for other contracts and applications that rely on canonical Bitcoin data.

- **Security-Oriented Design**: The contract opts for a design that encourages safety by default, with methods to ensure that only sufficiently confirmed blocks are utilized for critical operations.

- **Ethereum-Compatible Bitcoin Interactions**: Through the contract's interfaces, Ethereum applications can query Bitcoin blockchain data such as block hashes, heights, and timestamps, bridging the gap between the two blockchains.

## Code Structure

- `src/` contains the Solidity source files for the contract.
  - `BitcoinOracle.sol`: The main contract file that contains logic for submitting and processing block headers.
  - `BytesLib.sol`: A library for handling bytes operations.
  - `Endian.sol`: A library for handling endian conversions.
- `test/` comprises of comprehensive test cases for the contract functionality.
- `test_py/` contains Python scripts to test certain scenarios intractable directly through Solidity.
- `script/`
  - `Deploy.s.sol`: The script used for deploying the contract to the blockchain using Foundry.
- `docs/` contains documentation for this project.
- `foundry.toml`: Foundry configuration file.
- `remappings.txt`: Contains path remapping for dependencies used during compilation.

## Deployment

```shell
# Install Foundry
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Deploy using Foundry
forge script script/Deploy.s.sol:DeployScript --rpc-url <RPC_URL> --private-key <PRIVATE_KEY> --broadcast --verify --etherscan-api-key <ETHERSCAN_API_KEY>
```

## Testing

```shell
# Run Solidity tests with Foundry
forge test

# Run Python tests
anvil --fork-url <RPC_URL>
python3 test_py/dump_btc_headers.py
python3 test_py/submit.py
```

## Documentation

For a more comprehensive understanding of the Bitcoin Oracle contract, its design, and interaction with Bitcoin data formats, please refer to the following documentation:

- **Contract Interface**: For details on the specific functions provided by the Bitcoin Oracle contract, including parameters, return types, and usage, see [contract.md](docs/contract.md).

- **Design Principles**: To gain insights into the technical inner workings and design decisions of the Bitcoin Oracle contract, visit [design.md](docs/design.md).

- **Bitcoin Data Formats**: A guide to understanding the Bitcoin data formats used within the contract can be found in [bitcoin.md](docs/bitcoin.md).

These documents are meant to provide a deep dive into the technical aspects of the Bitcoin Oracle, facilitating both users and developers to understand and interact with the system effectively.
