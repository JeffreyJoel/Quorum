// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

/// @title IQVRoom Interface
/// @author Jeffrey Owoloko
/// @notice Interface for Quadratic Voting Room contracts
/// @dev Defines all events and errors used by QVRoom implementations

interface IQVRoom {
    /// Events ///
    
    /// @notice Emitted when a new voting session is created
    /// @param sessionId The ID of the created session
    /// @param name The name of the session
    /// @param creator The address that created the session
    /// @param startTime The start time of the session
    /// @param endTime The end time of the session
    event SessionCreated(
        uint256 indexed sessionId,
        string name,
        address creator,
        uint256 startTime,
        uint256 endTime
    );
    
    /// @notice Emitted when a proposal is added to a session
    /// @param sessionId The ID of the session
    /// @param proposalId The ID of the proposal
    /// @param description The description of the proposal
    event ProposalAdded(
        uint256 indexed sessionId,
        uint256 indexed proposalId,
        string description
    );
    
    /// @notice Emitted when a vote is cast
    /// @param voter The address of the voter
    /// @param sessionId The ID of the session
    /// @param proposalId The ID of the proposal
    /// @param credits The number of credits spent
    /// @param voteWeight The calculated vote weight (square root of credits)
    event VoteCast(
        address indexed voter,
        uint256 indexed sessionId,
        uint256 indexed proposalId,
        uint256 credits,
        uint256 voteWeight
    );
    
    /// @notice Emitted when a voter registers
    /// @param voter The address of the voter
    /// @param matNumber The matriculation number or identifier
    event VoterRegistered(address indexed voter, string matNumber);
    
    /// @notice Emitted when a voter gains access to the room
    /// @param voter The address of the voter
    event RoomAccessGranted(address indexed voter);
    
    /// @notice Emitted when a room is deactivated
    /// @param timestamp The time when the room was deactivated
    event RoomDeactivated(uint256 timestamp);
    
    /// @notice Emitted when base credits are updated
    /// @param newBaseCredits The new base credits value
    event BaseCreditsUpdated(uint8 newBaseCredits);

    /// Errors ///
    
    /// @notice Thrown when an invalid entry key is provided
    error InvalidEntryKey();
    
    /// @notice Thrown when a user is not authorized to perform an action
    error NotAuthorized();
    
    /// @notice Thrown when attempting to interact with an inactive room
    error RoomNotActive();
    
    /// @notice Thrown when attempting to interact with an inactive session
    error SessionNotActive();
    
    /// @notice Thrown when a voter has insufficient credits for a vote
    error InsufficientCredits();
    
    /// @notice Thrown when a voter is not registered
    error VoterNotRegistered();
    
    /// @notice Thrown when attempting to vote outside the session time window
    error SessionNotInProgress();
    
    /// @notice Thrown when time range parameters are invalid
    error InvalidTimeRange();
    
    /// @notice Thrown when no proposals are provided for a session
    error NoProposalsProvided();
    
    /// @notice Thrown when array parameters have mismatched lengths
    error MismatchedArrays();
    
    /// @notice Thrown when an invalid proposal ID is referenced
    error InvalidProposalId();
    
    /// @notice Thrown when a non-creator attempts a creator-only action
    error OnlyCreator();
}

