// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import "@interfaces/IQVRoom.sol";

/// @title Quadratic Voting Room
/// @author Jeffrey Owoloko
/// @notice Individual room contract for quadratic voting with sessions and proposals
/// @dev Each room is deployed as a separate contract instance via QVFactory

contract QVRoom is IQVRoom {
    struct VotingSession {
        string name;
        string description;
        uint256 startTime;
        uint256 endTime;
        uint256 creditsPerVoter;
        bool active;
        mapping(uint256 => Proposal) proposals;
        uint256 proposalCount;
        address creator;
        mapping(address => mapping(uint256 => uint256)) votesPerProposal; // voter => proposalId => votes
        mapping(address => uint256) voterCredits; // Credits per voter in this session
    }

    struct Proposal {
        string title;
        string description;
        uint256 voteCount;
    }

    struct ProposalInput {
        string title;
        string description;
    }

    struct Voter {
        string matNumber;
        bool isRegistered;
    }

    struct Vote {
        uint256 sessionId;
        uint256 proposalId;
        uint256 credits;
        uint256 timestamp;
    }

    /// State Variables ///
    string public name;
    string public description;
    bytes32 public entryKeyHash;
    bool public active;
    address public creator;
    uint256 public createdAt;
    uint256 public participantCount;
    
    mapping(uint256 => VotingSession) public sessions;
    uint256 public sessionCount;
    mapping(address => bool) public authorizedVoters;
    mapping(address => Voter) public voters;
    mapping(address => Vote[]) public userVoteHistory;
    
    uint8 public baseCredits = 100;

    /// Modifiers ///
    modifier onlyCreator() {
        if (msg.sender != creator) revert OnlyCreator();
        _;
    }

    modifier onlyAuthorized() {
        if (!authorizedVoters[msg.sender]) revert NotAuthorized();
        _;
    }

    modifier whenActive() {
        if (!active) revert RoomNotActive();
        _;
    }

    constructor(
        string memory _name,
        string memory _description,
        string memory _entryKey,
        address _creator
    ) {
        name = _name;
        description = _description;
        entryKeyHash = keccak256(abi.encodePacked(_entryKey));
        active = true;
        creator = _creator;
        createdAt = block.timestamp;
        
        // Auto-authorize room creator
        authorizedVoters[_creator] = true;
        participantCount = 1;
    }

    /// @notice Register a voter with their matNumber
    /// @param _matNumber The matriculation number or identifier for the voter
    function registerVoter(string memory _matNumber) external {
        voters[msg.sender].matNumber = _matNumber;
        voters[msg.sender].isRegistered = true;
        emit VoterRegistered(msg.sender, _matNumber);
    }

    /// @notice Join the room using an entry key
    /// @param _entryKey The entry key to access the room
    function joinRoom(string memory _entryKey) external whenActive {
        if (!voters[msg.sender].isRegistered) revert VoterNotRegistered();

        bytes32 providedKeyHash = keccak256(abi.encodePacked(_entryKey));
        if (providedKeyHash != entryKeyHash) revert InvalidEntryKey();

        if (!authorizedVoters[msg.sender]) {
            authorizedVoters[msg.sender] = true;
            participantCount += 1;
        }

        emit RoomAccessGranted(msg.sender);
    }

    /// @notice Create a new voting session with proposals
    /// @param _name Name of the voting session
    /// @param _description Description of the voting session
    /// @param _startTime Unix timestamp for session start
    /// @param _endTime Unix timestamp for session end
    /// @param _creditsPerVoter Credits allocated per voter (if 0, uses baseCredits)
    /// @param _proposals Array of proposals for this session
    function createVotingSession(
        string memory _name,
        string memory _description,
        uint256 _startTime,
        uint256 _endTime,
        uint256 _creditsPerVoter,
        ProposalInput[] memory _proposals
    ) external whenActive onlyAuthorized {
        if (_startTime <= block.timestamp) revert InvalidTimeRange();
        if (_endTime <= _startTime) revert InvalidTimeRange();
        if (_proposals.length == 0) revert NoProposalsProvided();

        uint256 sessionId = sessionCount++;
        VotingSession storage newSession = sessions[sessionId];
        newSession.name = _name;
        newSession.description = _description;
        newSession.startTime = _startTime;
        newSession.endTime = _endTime;
        newSession.creditsPerVoter = _creditsPerVoter > 0 ? _creditsPerVoter : baseCredits;
        newSession.creator = msg.sender;
        newSession.active = true;

        for (uint256 i = 0; i < _proposals.length; i++) {
            uint256 proposalId = newSession.proposalCount++;
            Proposal storage newProposal = newSession.proposals[proposalId];
            newProposal.title = _proposals[i].title;
            newProposal.description = _proposals[i].description;
            
            emit ProposalAdded(sessionId, proposalId, _proposals[i].description);
        }

        emit SessionCreated(sessionId, _name, msg.sender, _startTime, _endTime);
    }

    /// @notice Cast votes for multiple proposals in a session
    /// @param _sessionId The ID of the voting session
    /// @param _proposalIds Array of proposal IDs to vote on
    /// @param _credits Array of credits to spend on each proposal
    function castVote(
        uint256 _sessionId,
        uint256[] memory _proposalIds,
        uint256[] memory _credits
    ) external whenActive onlyAuthorized {
        VotingSession storage session = sessions[_sessionId];

        // Check session timing
        if (block.timestamp < session.startTime || block.timestamp > session.endTime) {
            revert SessionNotInProgress();
        }

        // Initialize credits for first-time voters in this session
        if (session.voterCredits[msg.sender] == 0) {
            session.voterCredits[msg.sender] = session.creditsPerVoter;
        }

        // Validate arrays
        if (_proposalIds.length != _credits.length) revert MismatchedArrays();

        // Process each vote
        for (uint256 i = 0; i < _proposalIds.length; i++) {
            uint256 proposalId = _proposalIds[i];
            uint256 credits = _credits[i];

            // Validate proposal ID
            if (proposalId >= session.proposalCount) revert InvalidProposalId();

            // Check if the voter has enough credits
            if (session.voterCredits[msg.sender] < credits) {
                revert InsufficientCredits();
            }

            // Calculate the vote weight using the square root of the credits
            uint256 voteWeight = _sqrt(credits);

            // Update the vote count for the proposal
            session.votesPerProposal[msg.sender][proposalId] += voteWeight;
            session.voterCredits[msg.sender] -= credits;
            session.proposals[proposalId].voteCount += voteWeight;

            // Record vote in history
            userVoteHistory[msg.sender].push(
                Vote({
                    sessionId: _sessionId,
                    proposalId: proposalId,
                    credits: credits,
                    timestamp: block.timestamp
                })
            );

            emit VoteCast(msg.sender, _sessionId, proposalId, credits, voteWeight);
        }
    }

    /// @notice Deactivate the room (only creator can do this)
    function deactivateRoom() external onlyCreator {
        active = false;
        emit RoomDeactivated(block.timestamp);
    }

    /// @notice Update base credits (only creator can do this)
    /// @param _newBaseCredits The new base credits value
    function updateBaseCredits(uint8 _newBaseCredits) external onlyCreator {
        baseCredits = _newBaseCredits;
        emit BaseCreditsUpdated(_newBaseCredits);
    }

    /// @notice Check if a user has access to the room
    /// @param _user The address to check
    /// @return True if the user is authorized
    function hasRoomAccess(address _user) external view returns (bool) {
        return authorizedVoters[_user];
    }

    /// @notice Get remaining credits for a voter in a session
    /// @param _sessionId The session ID
    /// @param _voter The voter address
    /// @return The remaining credits
    function getVoterCredits(
        uint256 _sessionId,
        address _voter
    ) external view returns (uint256) {
        return sessions[_sessionId].voterCredits[_voter];
    }

    /// @notice Get voter details
    /// @param _voter The voter address
    /// @return matNumber The matriculation number
    /// @return isRegistered Whether the voter is registered
    function getVoterDetails(
        address _voter
    ) external view returns (string memory matNumber, bool isRegistered) {
        Voter storage voter = voters[_voter];
        return (voter.matNumber, voter.isRegistered);
    }

    /// @notice Get vote history for a user
    /// @param _user The user address
    /// @return Array of votes cast by the user
    function getUserVoteHistory(
        address _user
    ) external view returns (Vote[] memory) {
        return userVoteHistory[_user];
    }

    /// @notice Get session details
    /// @param _sessionId The session ID
    /// @return sessionName The name of the session
    /// @return sessionDescription The description of the session
    /// @return startTime The start time of the session
    /// @return endTime The end time of the session
    /// @return creditsPerVoter The credits allocated per voter
    /// @return isActive Whether the session is active
    /// @return sessionCreator The address that created the session
    /// @return proposalCount The number of proposals in the session
    function getSessionDetails(
        uint256 _sessionId
    )
        external
        view
        returns (
            string memory sessionName,
            string memory sessionDescription,
            uint256 startTime,
            uint256 endTime,
            uint256 creditsPerVoter,
            bool isActive,
            address sessionCreator,
            uint256 proposalCount
        )
    {
        VotingSession storage session = sessions[_sessionId];
        return (
            session.name,
            session.description,
            session.startTime,
            session.endTime,
            session.creditsPerVoter,
            session.active,
            session.creator,
            session.proposalCount
        );
    }

    /// @notice Get proposal details
    /// @param _sessionId The session ID
    /// @param _proposalId The proposal ID
    /// @return title The title of the proposal
    /// @return proposalDescription The description of the proposal
    /// @return voteCount The number of votes received
    function getProposalDetails(
        uint256 _sessionId,
        uint256 _proposalId
    )
        external
        view
        returns (
            string memory title,
            string memory proposalDescription,
            uint256 voteCount
        )
    {
        VotingSession storage session = sessions[_sessionId];
        Proposal storage proposal = session.proposals[_proposalId];
        return (proposal.title, proposal.description, proposal.voteCount);
    }

    /// @notice Get votes cast by a voter for a specific proposal in a session
    /// @param _sessionId The session ID
    /// @param _voter The voter address
    /// @param _proposalId The proposal ID
    /// @return The number of votes cast
    function getVoterProposalVotes(
        uint256 _sessionId,
        address _voter,
        uint256 _proposalId
    ) external view returns (uint256) {
        if (_proposalId >= sessions[_sessionId].proposalCount) {
            revert InvalidProposalId();
        }

        return sessions[_sessionId].votesPerProposal[_voter][_proposalId];
    }

    /// @notice Get room information
    /// @return roomName The name of the room
    /// @return roomDescription The description of the room
    /// @return isActive Whether the room is active
    /// @return roomCreator The address that created the room
    /// @return roomCreatedAt The timestamp when the room was created
    /// @return roomParticipantCount The number of participants in the room
    /// @return roomSessionCount The number of sessions in the room
    function getRoomInfo()
        external
        view
        returns (
            string memory roomName,
            string memory roomDescription,
            bool isActive,
            address roomCreator,
            uint256 roomCreatedAt,
            uint256 roomParticipantCount,
            uint256 roomSessionCount
        )
    {
        return (
            name,
            description,
            active,
            creator,
            createdAt,
            participantCount,
            sessionCount
        );
    }

    /// Internal functions ///
    
    /// @notice Calculate square root using Babylonian method
    /// @param y The number to calculate square root of
    /// @return z The square root
    function _sqrt(uint256 y) internal pure returns (uint256 z) {
        if (y > 3) {
            z = y;
            uint256 x = y / 2 + 1;
            while (x < z) {
                z = x;
                x = (y / x + x) / 2;
            }
        } else if (y != 0) {
            z = 1;
        }
    }
}

