// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script, console} from "forge-std/Script.sol";
import {QVFactory} from "@voting/QVFactory.sol";

/// @title Complete Deployment Script with JSON Output
/// @notice Deploys QVFactory and saves addresses to deployments.json
contract DeployComplete is Script {
    QVFactory public factory;
    address[] public deployedRooms;

    struct RoomMetadata {
        string name;
        string description;
        address creator;
    }

    mapping(address => RoomMetadata) public roomMetadata;

    /// @notice Deploy factory and create a sample room
    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // Step 1: Deploy the factory
        factory = new QVFactory();
        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("===========================================");

        // Step 2: Try to get room configuration from environment (optional)
        try vm.envString("ROOM_NAME") returns (string memory roomName) {
            string memory roomDescription = vm.envString("ROOM_DESCRIPTION");

            // Create the room using the newly deployed factory
            address roomAddress = factory.createRoom(roomName, roomDescription);
            deployedRooms.push(roomAddress);

            // Save metadata for verification
            roomMetadata[roomAddress] =
                RoomMetadata({name: roomName, description: roomDescription, creator: msg.sender});

            console.log("\n--- Room Created ---");
            console.log("Room deployed at:", roomAddress);
            console.log("Room name:", roomName);
            console.log("--------------------\n");
        } catch {
            console.log("\nNo room configuration found in environment.");
            console.log("Skipping room creation. You can create rooms later using:");
            console.log("  forge script script/DeployQVRoom.s.sol --rpc-url <rpc> --broadcast");
            console.log("  with FACTORY_ADDRESS set to:", address(factory));
        }

        vm.stopBroadcast();

        // Log summary
        logDeploymentSummary();

        // Write addresses to JSON file
        writeDeploymentFile();
    }

    /// @notice Deploy factory and create multiple rooms
    function runWithRooms(string[] memory roomNames, string[] memory roomDescriptions)
        public
        returns (address factoryAddress, address[] memory roomAddresses)
    {
        require(roomNames.length == roomDescriptions.length, "Array length mismatch");

        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // Deploy factory
        factory = new QVFactory();
        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("===========================================\n");

        // Deploy rooms
        deployedRooms = new address[](roomNames.length);

        console.log("Creating", roomNames.length, "rooms...\n");

        for (uint256 i = 0; i < roomNames.length; i++) {
            deployedRooms[i] = factory.createRoom(roomNames[i], roomDescriptions[i]);

            // Save metadata for verification
            roomMetadata[deployedRooms[i]] =
                RoomMetadata({name: roomNames[i], description: roomDescriptions[i], creator: msg.sender});

            console.log("Room", i + 1, "deployed at:", deployedRooms[i]);
            console.log("  Name:", roomNames[i]);
            console.log("");
        }

        vm.stopBroadcast();

        // Log summary
        logDeploymentSummary();
        writeDeploymentFile();

        return (address(factory), deployedRooms);
    }

    /// @notice Deploy factory only (no rooms)
    function deployFactoryOnly() public returns (address) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        factory = new QVFactory();

        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("Deployer address:", vm.addr(deployerPrivateKey));
        console.log("===========================================");

        vm.stopBroadcast();

        writeDeploymentFile();

        return address(factory);
    }

    /// @notice Deploy factory and create a single room
    function deployWithRoom(string memory roomName, string memory roomDescription)
        public
        returns (address factoryAddress, address roomAddress)
    {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        // Deploy factory
        factory = new QVFactory();
        console.log("===========================================");
        console.log("QVFactory deployed at:", address(factory));
        console.log("===========================================\n");

        // Create room
        roomAddress = factory.createRoom(roomName, roomDescription);
        deployedRooms.push(roomAddress);

        // Save metadata for verification
        roomMetadata[roomAddress] = RoomMetadata({name: roomName, description: roomDescription, creator: msg.sender});

        console.log("--- Room Created ---");
        console.log("Room deployed at:", roomAddress);
        console.log("Room name:", roomName);
        console.log("--------------------\n");

        vm.stopBroadcast();

        logDeploymentSummary();
        writeDeploymentFile();

        return (address(factory), roomAddress);
    }

    /// @notice Write deployment addresses to JSON file
    function writeDeploymentFile() internal {
        string memory network = getNetworkName();

        // Build JSON structure
        string memory json = "deployment";
        vm.serializeUint(json, "timestamp", block.timestamp);
        vm.serializeUint(json, "chainId", block.chainid);
        vm.serializeString(json, "network", network);
        vm.serializeAddress(json, "factory", address(factory));
        vm.serializeAddress(json, "rooms", deployedRooms);

        // Add room metadata for verification
        if (deployedRooms.length > 0) {
            string memory roomsJson = "rooms_metadata";
            for (uint256 i = 0; i < deployedRooms.length; i++) {
                address roomAddr = deployedRooms[i];
                RoomMetadata memory metadata = roomMetadata[roomAddr];

                string memory roomKey = vm.toString(roomAddr);
                string memory roomData = "room_data";
                vm.serializeString(roomData, "name", metadata.name);
                vm.serializeString(roomData, "description", metadata.description);
                string memory roomDataJson = vm.serializeAddress(roomData, "creator", metadata.creator);

                if (i == deployedRooms.length - 1) {
                    roomsJson = vm.serializeString(roomsJson, roomKey, roomDataJson);
                } else {
                    vm.serializeString(roomsJson, roomKey, roomDataJson);
                }
            }
            vm.serializeString(json, "roomsMetadata", roomsJson);
        }

        string memory finalJson = vm.serializeAddress(json, "rooms", deployedRooms);

        // Write to file
        string memory filename = string.concat("deployments/", network, "-latest.json");
        vm.writeJson(finalJson, filename);

        console.log("\n[SAVED] Deployment saved to:", filename);
    }

    /// @notice Get network name from chain ID
    function getNetworkName() internal view returns (string memory) {
        uint256 chainId = block.chainid;

        if (chainId == 1) return "mainnet";
        if (chainId == 11155111) return "sepolia";
        if (chainId == 8453) return "base";
        if (chainId == 84532) return "base-sepolia";
        if (chainId == 42161) return "arbitrum";
        if (chainId == 421614) return "arbitrum-sepolia";
        if (chainId == 31337) return "anvil";

        return string.concat("chain-", vm.toString(chainId));
    }

    /// @notice Log deployment summary
    function logDeploymentSummary() internal view {
        console.log("\n========== DEPLOYMENT SUMMARY ==========");
        console.log("Factory Address:", address(factory));
        console.log("Total Rooms Created:", deployedRooms.length);

        if (deployedRooms.length > 0) {
            console.log("\nRoom Addresses:");
            for (uint256 i = 0; i < deployedRooms.length; i++) {
                console.log("  ", i + 1, ":", deployedRooms[i]);
            }
        }

        console.log("\n--- Next Steps ---");
        if (deployedRooms.length == 0) {
            console.log("Create rooms with:");
            console.log("  cast send", address(factory), 'createRoom(string,string) "Room Name" "Description"');
        } else {
            console.log("Interact with your rooms at the addresses above!");
            console.log("\nExample: Register as a voter");
            console.log("  cast send <ROOM_ADDRESS> 'registerVoter(string)' 'VOTER_ID_123'");
            console.log("\nExample: Join a room");
            console.log("  cast send <ROOM_ADDRESS> 'joinRoom()'");
        }
        console.log("========================================\n");
    }

    /// @notice Get deployed room addresses
    function getRooms() external view returns (address[] memory) {
        return deployedRooms;
    }

    /// @notice Get factory address
    function getFactory() external view returns (address) {
        return address(factory);
    }
}
