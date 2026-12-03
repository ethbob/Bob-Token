// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {BobToken} from "../src/BobToken.sol";

/// @notice Deploys BobToken and mints the initial supply to the deployer.
/// Local:   forge script script/Deploy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast --private-key <anvil key>
/// Sepolia: forge script script/Deploy.s.sol --rpc-url $SEPOLIA_RPC_URL --account <keystore name> --broadcast
contract Deploy is Script {
    uint256 internal constant INITIAL_SUPPLY = 100_000 ether;

    function run() external returns (BobToken token) {
        vm.startBroadcast();
        token = new BobToken(msg.sender, INITIAL_SUPPLY);
        vm.stopBroadcast();

        console.log("BobToken deployed at:", address(token));
        console.log("Owner:", token.owner());
        console.log("Total supply:", token.totalSupply());
    }
}
