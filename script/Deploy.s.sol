// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script, console2} from "forge-std/Script.sol";
import {BitcoinOracle} from "../src/BitcoinOracle.sol";

// forge script script/Deploy.s.sol:DeployScript --rpc-url https://rpc.sepolia.org --private-key $PRIVATE_KEY --broadcast --verify --etherscan-api-key $ETHERSCAN_API_KEY

contract DeployScript is Script {
    function setUp() public {}

    function run() public {
        console2.log("Deploying");
        vm.broadcast();
        bytes memory header =
            hex"00c00920fd0b1e4d949abbf9ddecb9acd61dd453a6ba5a36ab25010000000000000000005764eb5c54ba2927c2fd3318df1765a57f3e825ee0d4014ec56981b0aeedb63024377565952e04176a354c74";
        BitcoinOracle b = new BitcoinOracle(820512, header, true);
        console2.log("BitcoinOracle deployed at %s", address(b));
    }
}
