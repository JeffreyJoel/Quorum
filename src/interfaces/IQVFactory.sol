// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/// @title IQVFactory Interface
/// @author Jeffrey Owoloko
/// @notice Interface for Quadratic Voting Factory contracts
/// @dev Defines all events used by QVFactory implementations

interface IQVFactory {
    /// Events ///
    
    /// @notice Emitted when a new room is deployed
    /// @param roomAddress The address of the newly deployed room
    /// @param creator The address that created the room
    /// @param name The name of the room
    /// @param timestamp The time when the room was created
    event RoomDeployed(
        address indexed roomAddress,
        address indexed creator,
        string name,
        uint256 timestamp
    );
}

