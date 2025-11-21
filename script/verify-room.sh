#!/bin/bash
# verify-room.sh - Verify a room contract by fetching its data from blockchain

set -e

ROOM_ADDRESS=$1
RPC_URL=${2:-$SEPOLIA_RPC_URL}
CHAIN_ID=${3:-11155111}
API_KEY=${4:-$ETHERSCAN_API_KEY}

if [ -z "$ROOM_ADDRESS" ]; then
    echo "Usage: ./script/verify-room.sh <ROOM_ADDRESS> [RPC_URL] [CHAIN_ID] [API_KEY]"
    echo ""
    echo "Example:"
    echo "  ./script/verify-room.sh 0x123... \$SEPOLIA_RPC_URL 11155111 \$ETHERSCAN_API_KEY"
    exit 1
fi

echo "🔍 Fetching room data from blockchain..."
echo "Room: $ROOM_ADDRESS"
echo "RPC: $RPC_URL"
echo ""

# Fetch room info from blockchain
ROOM_DATA=$(cast call $ROOM_ADDRESS \
    "getRoomInfo()(string,string,bool,address,uint256,uint256,uint256)" \
    --rpc-url $RPC_URL 2>&1)

if [ $? -ne 0 ]; then
    echo "❌ Failed to fetch room data from blockchain"
    echo "Error: $ROOM_DATA"
    echo ""
    echo "Make sure:"
    echo "  1. Room address is correct"
    echo "  2. RPC URL is valid"
    echo "  3. Contract is deployed on this network"
    exit 1
fi

# Parse the output (cast returns tuple)
# Format: ("Name", "Description", true, 0x..., timestamp, count, count)
ROOM_NAME=$(echo "$ROOM_DATA" | sed -n 's/.*"\([^"]*\)".*/\1/p' | head -1)
ROOM_DESCRIPTION=$(echo "$ROOM_DATA" | sed -n 's/.*"\([^"]*\)".*/\1/p' | tail -1)
CREATOR_ADDRESS=$(echo "$ROOM_DATA" | grep -oE '0x[a-fA-F0-9]{40}' | head -1)

echo "📋 Room Information:"
echo "  Name: $ROOM_NAME"
echo "  Description: $ROOM_DESCRIPTION"
echo "  Creator: $CREATOR_ADDRESS"
echo ""

# Encode constructor arguments
CONSTRUCTOR_ARGS=$(cast abi-encode "constructor(string,string,address)" \
    "$ROOM_NAME" \
    "$ROOM_DESCRIPTION" \
    "$CREATOR_ADDRESS")

echo "🔧 Constructor Args (encoded): $CONSTRUCTOR_ARGS"
echo ""

# Verify the contract
echo "✅ Verifying contract on Etherscan..."
forge verify-contract $ROOM_ADDRESS \
    src/contracts/Voting/QVRoom.sol:QVRoom \
    --constructor-args $CONSTRUCTOR_ARGS \
    --chain-id $CHAIN_ID \
    --etherscan-api-key $API_KEY \
    --watch

echo ""
echo "🎉 Verification complete!"

