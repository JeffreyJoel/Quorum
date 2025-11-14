// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "@voting/QVRoom.sol";
import "@interfaces/IQVFactory.sol";

/// @title Quadratic Voting Factory
/// @author Jeffrey Owoloko
/// @notice Factory contract for deploying individual QV Room contracts
/// @dev Each room is a separate contract instance for better isolation and scalability

contract QVFactory is IQVFactory {
    /// State Variables ///
    address[] public allRooms;
    mapping(address => address[]) public roomsByCreator;
    mapping(address => bool) public isRoom;

    /// @notice Deploy a new QV Room contract
    /// @param _name The name of the room
    /// @param _description The description of the room
    /// @param _entryKey The entry key for the room (will be hashed)
    /// @return roomAddress The address of the newly deployed room
    function createRoom(
        string memory _name,
        string memory _description,
        string memory _entryKey
    ) external returns (address roomAddress) {
        // Deploy new QVRoom contract
        QVRoom newRoom = new QVRoom(
            _name,
            _description,
            _entryKey,
            msg.sender
        );
        
        roomAddress = address(newRoom);
        
        // Track the room
        allRooms.push(roomAddress);
        roomsByCreator[msg.sender].push(roomAddress);
        isRoom[roomAddress] = true;
        
        emit RoomDeployed(roomAddress, msg.sender, _name, block.timestamp);
        
        return roomAddress;
    }
    
    /// @notice Get all rooms created by a specific creator
    /// @param _creator The address of the creator
    /// @return An array of room addresses
    function getRoomsByCreator(address _creator) external view returns (address[] memory) {
        return roomsByCreator[_creator];
    }
    
    /// @notice Get all deployed rooms
    /// @return An array of all room addresses
    function getAllRooms() external view returns (address[] memory) {
        return allRooms;
    }
    
    /// @notice Get the total number of rooms deployed
    /// @return The count of all rooms
    function getRoomCount() external view returns (uint256) {
        return allRooms.length;
    }
    
    /// @notice Check if an address is a valid room deployed by this factory
    /// @param _room The address to check
    /// @return True if the address is a room from this factory
    function isValidRoom(address _room) external view returns (bool) {
        return isRoom[_room];
    }
}

