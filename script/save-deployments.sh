#!/bin/bash
# save-deployments.sh - Extract addresses from broadcast files

set -e

SCRIPT_NAME="DeployComplete.s.sol"
CHAIN_ID=${1:-31337}  # Default to Anvil

BROADCAST_FILE="broadcast/$SCRIPT_NAME/$CHAIN_ID/run-latest.json"

if [ ! -f "$BROADCAST_FILE" ]; then
    echo "❌ No broadcast file found at $BROADCAST_FILE"
    exit 1
fi

echo "📝 Extracting deployment addresses..."

# Extract factory address (first contract deployed)
FACTORY_ADDRESS=$(jq -r '.transactions[] | select(.contractName == "QVFactory") | .contractAddress' "$BROADCAST_FILE" | head -1)

# Extract all room addresses
ROOM_ADDRESSES=$(jq -r '.transactions[] | select(.contractName == "QVRoom") | .contractAddress' "$BROADCAST_FILE")

# Save to .env file
echo ""
echo "# Deployment Addresses (Auto-generated)" >> .env
echo "# Deployed on $(date)" >> .env
echo "FACTORY_ADDRESS=$FACTORY_ADDRESS" >> .env

if [ -n "$ROOM_ADDRESSES" ]; then
    echo "$ROOM_ADDRESSES" | while read -r room; do
        echo "ROOM_ADDRESS=$room" >> .env
    done
fi

echo ""
echo "✅ Addresses saved to .env:"
echo "Factory: $FACTORY_ADDRESS"
if [ -n "$ROOM_ADDRESSES" ]; then
    echo "Rooms:"
    echo "$ROOM_ADDRESSES"
fi

