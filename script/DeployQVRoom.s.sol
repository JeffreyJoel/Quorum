// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {Script, console} from "forge-std/Script.sol";
import "@voting/QVFactory.sol";
import "@voting/QVRoom.sol";

/// @title Deploy QV Room Script
/// @notice Script to deploy QV Rooms through an existing QVFactory
/// @dev Run with: forge script script/DeployQVRoom.s.sol:DeployQVRoom --rpc-url <your_rpc_url> --broadcast

contract DeployQVRoom is Script {
    QVFactory public factory;
    address public roomAddress;

    /// @notice Deploy a room using an existing factory
    /// @dev Set FACTORY_ADDRESS in environment variables, or optionally ROOM_NAME and ROOM_DESCRIPTION
    function run() public {
        // Get configuration from environment variables
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address factoryAddress = vm.envAddress("FACTORY_ADDRESS");

        // Use env vars if set, otherwise use defaults
        string memory roomName = vm.envOr("ROOM_NAME", string("Test Room"));
        string memory roomDescription = vm.envOr("ROOM_DESCRIPTION", string("Test Room Description"));

        // Connect to existing factory
        factory = QVFactory(factoryAddress);

        // Start broadcasting transactions
        vm.startBroadcast(deployerPrivateKey);

        // Create room through factory
        roomAddress = factory.createRoom(roomName, roomDescription);

        console.log("===========================================");
        console.log("Room deployed at:", roomAddress);
        console.log("Room name:", roomName);
        console.log("Factory address:", factoryAddress);
        console.log("Room creator:", vm.addr(deployerPrivateKey));
        console.log("===========================================");

        vm.stopBroadcast();

        // Log room details
        logRoomDetails(roomAddress);
    }

    /// @notice Deploy a room with a specific factory address (no env vars needed)
    /// @param factoryAddress The address of the deployed factory
    /// @param roomName The name of the room
    /// @param roomDescription The description of the room
    function runWithFactory(address factoryAddress, string memory roomName, string memory roomDescription)
        public
        returns (address)
    {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        factory = QVFactory(factoryAddress);

        vm.startBroadcast(deployerPrivateKey);

        roomAddress = factory.createRoom(roomName, roomDescription);

        console.log("===========================================");
        console.log("Room deployed at:", roomAddress);
        console.log("Room name:", roomName);
        console.log("Factory address:", factoryAddress);
        console.log("===========================================");

        vm.stopBroadcast();

        logRoomDetails(roomAddress);

        return roomAddress;
    }

    /// @notice Deploy a room with explicit parameters (for testing or manual deployment)
    /// @param factoryAddress The address of the QVFactory contract
    /// @param roomName The name of the room
    /// @param roomDescription The description of the room
    function deployRoom(address factoryAddress, string memory roomName, string memory roomDescription)
        public
        returns (address)
    {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        factory = QVFactory(factoryAddress);

        vm.startBroadcast(deployerPrivateKey);

        roomAddress = factory.createRoom(roomName, roomDescription);

        console.log("===========================================");
        console.log("Room deployed at:", roomAddress);
        console.log("Room name:", roomName);
        console.log("===========================================");

        vm.stopBroadcast();

        return roomAddress;
    }

    /// @notice Deploy multiple rooms in batch
    /// @param factoryAddress The address of the QVFactory contract
    /// @param roomNames Array of room names
    /// @param roomDescriptions Array of room descriptions
    function deployMultipleRooms(address factoryAddress, string[] memory roomNames, string[] memory roomDescriptions)
        public
        returns (address[] memory)
    {
        require(roomNames.length == roomDescriptions.length, "Array length mismatch");

        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        factory = QVFactory(factoryAddress);

        address[] memory deployedRooms = new address[](roomNames.length);

        vm.startBroadcast(deployerPrivateKey);

        console.log("===========================================");
        console.log("Deploying", roomNames.length, "rooms...");
        console.log("===========================================");

        for (uint256 i = 0; i < roomNames.length; i++) {
            deployedRooms[i] = factory.createRoom(roomNames[i], roomDescriptions[i]);
            console.log("Room", i + 1, "deployed at:", deployedRooms[i]);
            console.log("  Name:", roomNames[i]);
        }

        console.log("===========================================");
        console.log("Total rooms deployed:", deployedRooms.length);
        console.log("===========================================");

        vm.stopBroadcast();

        return deployedRooms;
    }

    /// @notice Test deployment without private key
    function runTest(address factoryAddress, string memory roomName, string memory roomDescription)
        public
        returns (address)
    {
        factory = QVFactory(factoryAddress);

        vm.startBroadcast();

        roomAddress = factory.createRoom(roomName, roomDescription);

        console.log("===========================================");
        console.log("Test Room deployed at:", roomAddress);
        console.log("Room name:", roomName);
        console.log("===========================================");

        vm.stopBroadcast();

        logRoomDetails(roomAddress);

        return roomAddress;
    }

    /// @notice Log room details
    function logRoomDetails(address _roomAddress) internal view {
        QVRoom room = QVRoom(_roomAddress);

        (
            string memory roomName,
            string memory roomDescription,
            bool isActive,
            address roomCreator,
            uint256 roomCreatedAt,
            uint256 roomParticipantCount,
            uint256 roomSessionCount
        ) = room.getRoomInfo();

        console.log("\n--- Room Details ---");
        console.log("Name:", roomName);
        console.log("Description:", roomDescription);
        console.log("Active:", isActive);
        console.log("Creator:", roomCreator);
        console.log("Created at:", roomCreatedAt);
        console.log("Participant count:", roomParticipantCount);
        console.log("Session count:", roomSessionCount);
        console.log("--------------------\n");
    }
}
