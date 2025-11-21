#!/bin/bash
# verify-deployments.sh - Verify all deployed contracts from deployment file

set -e

NETWORK=${1:-sepolia}
DEPLOYMENT_FILE="deployments/${NETWORK}-latest.json"

if [ ! -f "$DEPLOYMENT_FILE" ]; then
    echo "❌ No deployment found for network: $NETWORK"
    echo "Available deployments:"
    ls -1 deployments/*.json 2>/dev/null || echo "  (none)"
    exit 1
fi

echo "🔍 Verifying contracts from: $DEPLOYMENT_FILE"
echo ""

# Extract data
FACTORY_ADDRESS=$(jq -r '.factory' "$DEPLOYMENT_FILE")
CHAIN_ID=$(jq -r '.chainId' "$DEPLOYMENT_FILE")

# Set Etherscan API key based on network
case $NETWORK in
    "sepolia"|"mainnet")
        API_KEY=${ETHERSCAN_API_KEY}
        ;;
    "base"|"base-sepolia")
        API_KEY=${BASESCAN_API_KEY}
        ;;
    "arbitrum"|"arbitrum-sepolia")
        API_KEY=${ARBISCAN_API_KEY}
        ;;
    *)
        API_KEY=${ETHERSCAN_API_KEY}
        ;;
esac

if [ -z "$API_KEY" ]; then
    echo "⚠️  Warning: No API key found for network: $NETWORK"
    echo "Set ETHERSCAN_API_KEY or network-specific API key in .env"
    exit 1
fi

echo "📍 Network: $NETWORK (Chain ID: $CHAIN_ID)"
echo ""

# Verify Factory
echo "🏭 Verifying Factory at: $FACTORY_ADDRESS"
forge verify-contract $FACTORY_ADDRESS \
    src/contracts/Voting/QVFactory.sol:QVFactory \
    --chain-id $CHAIN_ID \
    --etherscan-api-key $API_KEY \
    --watch || echo "⚠️  Factory verification failed or already verified"

echo ""

# Verify each room
ROOM_COUNT=$(jq -r '.rooms | length' "$DEPLOYMENT_FILE")

if [ "$ROOM_COUNT" -eq 0 ]; then
    echo "🏠 No rooms to verify"
else
    echo "🏠 Verifying $ROOM_COUNT room(s)..."
    echo ""
    
    for i in $(seq 0 $(($ROOM_COUNT - 1))); do
        ROOM_ADDRESS=$(jq -r ".rooms[$i]" "$DEPLOYMENT_FILE")
        
        echo "[$((i+1))/$ROOM_COUNT] Verifying room at: $ROOM_ADDRESS"
        
        # Get room info from blockchain
        ROOM_INFO=$(cast call $ROOM_ADDRESS "getRoomInfo()(string,string,bool,address,uint256,uint256,uint256)" --rpc-url ${SEPOLIA_RPC_URL} 2>/dev/null || echo "")
        
        if [ -n "$ROOM_INFO" ]; then
            # Parse room info - this is simplified, adjust based on actual output format
            # For now, we'll need the user to provide room details or read from chain
            echo "  → Room found on-chain"
            echo "  ℹ️  Note: To verify, you need room constructor args (name, description, creator)"
            echo "  Run: make verify-room ROOM_ADDRESS=$ROOM_ADDRESS ROOM_NAME=\"...\" ROOM_DESCRIPTION=\"...\" CREATOR_ADDRESS=\"...\""
        else
            echo "  ⚠️  Could not fetch room info"
        fi
        
        echo ""
    done
fi

echo "✅ Verification process complete!"
echo ""
echo "📝 Next steps:"
echo "  - Check Etherscan for verification status"
echo "  - For rooms, provide constructor args to verify manually"

