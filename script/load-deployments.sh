#!/bin/bash
# load-deployments.sh - Load deployment addresses into environment

set -e

NETWORK=${1:-anvil}
DEPLOYMENT_FILE="deployments/${NETWORK}-latest.json"

if [ ! -f "$DEPLOYMENT_FILE" ]; then
    echo "❌ No deployment found for network: $NETWORK"
    echo "Available deployments:"
    ls -1 deployments/*.json 2>/dev/null || echo "  (none)"
    exit 1
fi

echo "📂 Loading deployment from: $DEPLOYMENT_FILE"
echo ""

# Extract addresses
FACTORY_ADDRESS=$(jq -r '.factory' "$DEPLOYMENT_FILE")
ROOMS=$(jq -r '.rooms[]?' "$DEPLOYMENT_FILE")
CHAIN_ID=$(jq -r '.chainId' "$DEPLOYMENT_FILE")
TIMESTAMP=$(jq -r '.timestamp' "$DEPLOYMENT_FILE")

# Display info
echo "🏭 Factory: $FACTORY_ADDRESS"
echo "🔗 Chain ID: $CHAIN_ID"
echo "📅 Deployed: $(date -r $TIMESTAMP 2>/dev/null || date -d @$TIMESTAMP 2>/dev/null || echo $TIMESTAMP)"

if [ -n "$ROOMS" ]; then
    echo ""
    echo "🏠 Rooms:"
    echo "$ROOMS" | while read -r room; do
        echo "  - $room"
    done
    FIRST_ROOM=$(echo "$ROOMS" | head -1)
else
    echo ""
    echo "🏠 Rooms: (none)"
    FIRST_ROOM=""
fi

echo ""
echo "📝 To use these addresses, run:"
echo ""
echo "  export FACTORY_ADDRESS=$FACTORY_ADDRESS"
if [ -n "$FIRST_ROOM" ]; then
    echo "  export ROOM_ADDRESS=$FIRST_ROOM"
fi
echo ""
echo "Or source this script:"
echo "  source <(./script/load-deployments.sh $NETWORK)"

