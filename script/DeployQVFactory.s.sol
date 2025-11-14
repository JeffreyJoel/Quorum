// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script, console} from "forge-std/Script.sol";
import "@voting/QVFactory.sol";

/// @title Deploy QV Factory Script
/// @notice Script to deploy the Quadratic Voting Factory contract
/// @dev Run with: forge script script/DeployQVFactory.s.sol:DeployQVFactory --rpc-url <your_rpc_url> --broadcast --verify

contract DeployQVFactory is Script {
    QVFactory public factory;

    function setUp() public {}

    function run() public {
        // Get the deployer's private key from environment
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Deploy the QVFactory
        factory = new QVFactory();

        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("Deployer address:", vm.addr(deployerPrivateKey));
        console.log("===========================================");

        vm.stopBroadcast();
    }

    /// @notice Run deployment without private key (for testing)
    function runTest() public {
        vm.startBroadcast();

        factory = new QVFactory();

        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("===========================================");

        vm.stopBroadcast();
    }
}
