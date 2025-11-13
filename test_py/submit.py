# anvil --fork-url https://rpc.ankr.com/eth/9b4c185910e116c4c899f349e1616730dbe94ec45dee6c5ffaa7e1f1a64c168d --prune-history 5

from web3 import Web3, HTTPProvider
from web3.middleware import geth_poa_middleware
from solcx import compile_files, install_solc, set_solc_version

start = 0 // 2016 * 2016
testnet = True

w3 = Web3(HTTPProvider('http://127.0.0.1:8545'))

w3.middleware_onion.inject(geth_poa_middleware, layer=0)

install_solc(version='0.8.19')
set_solc_version('0.8.19')

compiled_sol = compile_files('src/BitcoinOracle.sol', optimize=True, optimize_runs=999999, output_values=['abi', 'bin'])

contract_interface = compiled_sol['src/BitcoinOracle.sol:BitcoinOracle']
bytecode = contract_interface['bin']
abi = contract_interface['abi']

headers = []
with open('btc_testnet_headers.txt' if testnet else 'btc_headers.txt') as f:
    for line in f:
        height, header = line.split()
        height = int(height)
        header = bytes.fromhex(header)
        assert height == len(headers)
        assert len(header) == 80
        headers.append(header)

end = len(headers)

bitcoin_oracle = w3.eth.contract(abi=abi, bytecode=bytecode)
tx_hash = bitcoin_oracle.constructor(start, headers[start], not testnet).transact()
receipt = w3.eth.wait_for_transaction_receipt(tx_hash)
assert receipt['status']
deployed_addr = receipt["contractAddress"]
print(deployed_addr)
bitcoin_oracle = w3.eth.contract(abi=abi, address=deployed_addr)

batch_size = 100
for batch_start in range(start + 1, end, batch_size):
    batch_end = min(batch_start + batch_size, end)
    print(batch_start)
    batch_headers = headers[batch_start:batch_end]
    tx_hash = bitcoin_oracle.functions.batchSubmitHeader(batch_headers).transact({'gas': 30000000})
    receipt = w3.eth.wait_for_transaction_receipt(tx_hash)
    assert receipt['status']
