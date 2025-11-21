.PHONY: help install build test clean deploy-local deploy-factory deploy-complete deploy-room verify-factory verify-room anvil

# Load environment variables from .env file
-include .env
export

# Default target
.DEFAULT_GOAL := help

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

##@ General

help: ## Display this help message
	@echo "$(BLUE)Quorum - Quadratic Voting Deployment$(NC)"
	@echo ""
	@awk 'BEGIN {FS = ":.*##"; printf "Usage: make $(GREEN)<target>$(NC)\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2 } /^##@/ { printf "\n$(BLUE)%s$(NC)\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

install: ## Install dependencies
	@echo "$(BLUE)Installing Foundry dependencies...$(NC)"
	forge install
	@echo "$(GREEN)✓ Dependencies installed$(NC)"

##@ Build & Test

build: ## Build the project
	@echo "$(BLUE)Building contracts...$(NC)"
	forge build
	@echo "$(GREEN)✓ Build complete$(NC)"

clean: ## Clean build artifacts
	@echo "$(BLUE)Cleaning build artifacts...$(NC)"
	forge clean
	@echo "$(GREEN)✓ Clean complete$(NC)"

test: ## Run tests
	@echo "$(BLUE)Running tests...$(NC)"
	forge test -vvv

test-gas: ## Run tests with gas reporting
	@echo "$(BLUE)Running tests with gas reporting...$(NC)"
	forge test --gas-report

snapshot: ## Create gas snapshot
	@echo "$(BLUE)Creating gas snapshot...$(NC)"
	forge snapshot

##@ Local Development

init-deployments: ## Create deployments directory
	@mkdir -p deployments
	@echo "$(GREEN)✓ Deployments directory created$(NC)"

anvil: ## Start local Anvil node
	@echo "$(BLUE)Starting Anvil...$(NC)"
	@echo "$(YELLOW)Press Ctrl+C to stop$(NC)"
	anvil

deploy-local: init-deployments ## Deploy factory + room to local Anvil (requires ROOM_NAME and ROOM_DESCRIPTION)
	@echo "$(BLUE)Deploying to local Anvil...$(NC)"
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--rpc-url http://localhost:8545 \
		--broadcast \
		--private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
	@echo "$(GREEN)✓ Local deployment complete$(NC)"

deploy-local-factory: ## Deploy only factory to local Anvil
	@echo "$(BLUE)Deploying factory to local Anvil...$(NC)"
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--sig "deployFactoryOnly()" \
		--rpc-url http://localhost:8545 \
		--broadcast \
		--private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
	@echo "$(GREEN)✓ Factory deployed locally$(NC)"

##@ Testnet Deployment (Sepolia)

deploy-sepolia: init-deployments ## Deploy factory + room to Sepolia (requires ROOM_NAME, ROOM_DESCRIPTION)
	@echo "$(BLUE)Deploying to Sepolia...$(NC)"
	@if [ -z "$(SEPOLIA_RPC_URL)" ]; then \
		echo "$(RED)Error: SEPOLIA_RPC_URL not set$(NC)"; \
		exit 1; \
	fi
	@if [ -z "$(PRIVATE_KEY)" ]; then \
		echo "$(RED)Error: PRIVATE_KEY not set$(NC)"; \
		exit 1; \
	fi
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--broadcast \
		--verify
	@echo "$(GREEN)✓ Sepolia deployment complete$(NC)"

deploy-sepolia-factory: ## Deploy only factory to Sepolia
	@echo "$(BLUE)Deploying factory to Sepolia...$(NC)"
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--sig "deployFactoryOnly()" \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--broadcast \
		--verify
	@echo "$(GREEN)✓ Factory deployed to Sepolia$(NC)"

deploy-sepolia-room: ## Deploy room to existing Sepolia factory (requires FACTORY_ADDRESS, ROOM_NAME, ROOM_DESCRIPTION)
	@echo "$(BLUE)Deploying room to Sepolia...$(NC)"
	@if [ -z "$(FACTORY_ADDRESS)" ]; then \
		echo "$(RED)Error: FACTORY_ADDRESS not set$(NC)"; \
		exit 1; \
	fi
	@forge script script/DeployQVRoom.s.sol:DeployQVRoom \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--broadcast
	@echo "$(GREEN)✓ Room deployed to Sepolia$(NC)"

##@ Mainnet Deployment

deploy-mainnet: init-deployments ## Deploy factory + room to Mainnet (requires confirmation)
	@echo "$(RED)⚠️  WARNING: You are about to deploy to MAINNET!$(NC)"
	@echo "$(YELLOW)Press Ctrl+C to cancel, or Enter to continue...$(NC)"
	@read confirm
	@echo "$(BLUE)Deploying to Mainnet...$(NC)"
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--rpc-url $(MAINNET_RPC_URL) \
		--broadcast \
		--verify \
		--slow
	@echo "$(GREEN)✓ Mainnet deployment complete$(NC)"

deploy-mainnet-factory: ## Deploy only factory to Mainnet (requires confirmation)
	@echo "$(RED)⚠️  WARNING: You are about to deploy to MAINNET!$(NC)"
	@echo "$(YELLOW)Press Ctrl+C to cancel, or Enter to continue...$(NC)"
	@read confirm
	@echo "$(BLUE)Deploying factory to Mainnet...$(NC)"
	@forge script script/DeployComplete.s.sol:DeployComplete \
		--sig "deployFactoryOnly()" \
		--rpc-url $(MAINNET_RPC_URL) \
		--broadcast \
		--verify \
		--slow
	@echo "$(GREEN)✓ Factory deployed to Mainnet$(NC)"

##@ Verification

verify-factory: ## Verify factory contract (requires FACTORY_ADDRESS, ETHERSCAN_API_KEY)
	@echo "$(BLUE)Verifying factory contract...$(NC)"
	@if [ -z "$(FACTORY_ADDRESS)" ]; then \
		echo "$(RED)Error: FACTORY_ADDRESS not set$(NC)"; \
		exit 1; \
	fi
	@forge verify-contract $(FACTORY_ADDRESS) \
		src/contracts/Voting/QVFactory.sol:QVFactory \
		--chain-id $(CHAIN_ID) \
		--etherscan-api-key $(ETHERSCAN_API_KEY) \
		--watch
	@echo "$(GREEN)✓ Factory verified$(NC)"

verify-room: ## Verify room contract (requires ROOM_ADDRESS, ROOM_NAME, ROOM_DESCRIPTION, CREATOR_ADDRESS)
	@echo "$(BLUE)Verifying room contract...$(NC)"
	@if [ -z "$(ROOM_ADDRESS)" ]; then \
		echo "$(RED)Error: ROOM_ADDRESS not set$(NC)"; \
		exit 1; \
	fi
	@if [ -z "$(ROOM_NAME)" ]; then \
		echo "$(RED)Error: ROOM_NAME not set$(NC)"; \
		exit 1; \
	fi
	@if [ -z "$(CREATOR_ADDRESS)" ]; then \
		echo "$(RED)Error: CREATOR_ADDRESS not set$(NC)"; \
		exit 1; \
	fi
	@echo "$(YELLOW)Constructor args:$(NC)"
	@echo "  Name: $(ROOM_NAME)"
	@echo "  Description: $(ROOM_DESCRIPTION)"
	@echo "  Creator: $(CREATOR_ADDRESS)"
	@forge verify-contract $(ROOM_ADDRESS) \
		src/contracts/Voting/QVRoom.sol:QVRoom \
		--constructor-args $$(cast abi-encode "constructor(string,string,address)" "$(ROOM_NAME)" "$(ROOM_DESCRIPTION)" "$(CREATOR_ADDRESS)") \
		--chain-id $(CHAIN_ID) \
		--etherscan-api-key $(ETHERSCAN_API_KEY) \
		--watch
	@echo "$(GREEN)✓ Room verified$(NC)"

verify-all: ## Verify all contracts from deployment file (requires NETWORK, e.g., sepolia)
	@echo "$(BLUE)Verifying all contracts for network: $(NETWORK)$(NC)"
	@./script/verify-deployments.sh $(NETWORK)

verify-sepolia-deployment: ## Verify Sepolia deployment (factory + rooms)
	@$(MAKE) verify-all NETWORK=sepolia

verify-mainnet-deployment: ## Verify Mainnet deployment (factory + rooms)
	@$(MAKE) verify-all NETWORK=mainnet

verify-room-auto: ## Auto-verify room by fetching data from blockchain (requires ROOM_ADDRESS)
	@echo "$(BLUE)Auto-verifying room...$(NC)"
	@if [ -z "$(ROOM_ADDRESS)" ]; then \
		echo "$(RED)Error: ROOM_ADDRESS not set$(NC)"; \
		echo "Usage: make verify-room-auto ROOM_ADDRESS=0x..."; \
		exit 1; \
	fi
	@./script/verify-room.sh $(ROOM_ADDRESS) $(SEPOLIA_RPC_URL) $(CHAIN_ID) $(ETHERSCAN_API_KEY)

##@ Interaction (Cast Commands)

check-balance: ## Check deployer balance (requires DEPLOYER_ADDRESS)
	@echo "$(BLUE)Checking balance...$(NC)"
	@cast balance $(DEPLOYER_ADDRESS) --rpc-url $(SEPOLIA_RPC_URL)

get-rooms: ## Get all rooms from factory (requires FACTORY_ADDRESS)
	@echo "$(BLUE)Getting all rooms...$(NC)"
	@cast call $(FACTORY_ADDRESS) "getAllRooms()(address[])" --rpc-url $(SEPOLIA_RPC_URL)

get-room-count: ## Get total room count (requires FACTORY_ADDRESS)
	@echo "$(BLUE)Getting room count...$(NC)"
	@cast call $(FACTORY_ADDRESS) "getRoomCount()(uint256)" --rpc-url $(SEPOLIA_RPC_URL)

get-room-info: ## Get room info (requires ROOM_ADDRESS)
	@echo "$(BLUE)Getting room info...$(NC)"
	@cast call $(ROOM_ADDRESS) "getRoomInfo()(string,string,bool,address,uint256,uint256,uint256)" --rpc-url $(SEPOLIA_RPC_URL)

create-room: ## Create a room via cast (requires FACTORY_ADDRESS, ROOM_NAME, ROOM_DESCRIPTION)
	@echo "$(BLUE)Creating room...$(NC)"
	@cast send $(FACTORY_ADDRESS) \
		'createRoom(string,string)' \
		"$(ROOM_NAME)" \
		"$(ROOM_DESCRIPTION)" \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--private-key $(PRIVATE_KEY)
	@echo "$(GREEN)✓ Room created$(NC)"

register-voter: ## Register as voter (requires ROOM_ADDRESS, VOTER_ID)
	@echo "$(BLUE)Registering voter...$(NC)"
	@cast send $(ROOM_ADDRESS) \
		'registerVoter(string)' \
		"$(VOTER_ID)" \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--private-key $(PRIVATE_KEY)
	@echo "$(GREEN)✓ Voter registered$(NC)"

join-room: ## Join a room (requires ROOM_ADDRESS)
	@echo "$(BLUE)Joining room...$(NC)"
	@cast send $(ROOM_ADDRESS) \
		'joinRoom()' \
		--rpc-url $(SEPOLIA_RPC_URL) \
		--private-key $(PRIVATE_KEY)
	@echo "$(GREEN)✓ Joined room$(NC)"

##@ Utilities

load-deployments: ## Load latest deployment addresses into environment
	@echo "$(BLUE)Loading deployment addresses...$(NC)"
	@if [ -f deployments/anvil-latest.json ]; then \
		export FACTORY_ADDRESS=$$(jq -r '.factory' deployments/anvil-latest.json); \
		export ROOM_ADDRESS=$$(jq -r '.rooms[0]' deployments/anvil-latest.json); \
		echo "$(GREEN)✓ Loaded from deployments/anvil-latest.json$(NC)"; \
		echo "Factory: $$FACTORY_ADDRESS"; \
		echo "Room: $$ROOM_ADDRESS"; \
	else \
		echo "$(YELLOW)No deployment file found$(NC)"; \
	fi

show-deployments: ## Show all saved deployments
	@echo "$(BLUE)Saved Deployments:$(NC)"
	@for file in deployments/*.json; do \
		if [ -f "$$file" ]; then \
			echo "\n📄 $$file"; \
			jq '.' "$$file"; \
		fi \
	done

fmt: ## Format code
	@echo "$(BLUE)Formatting code...$(NC)"
	forge fmt
	@echo "$(GREEN)✓ Code formatted$(NC)"

lint: ## Run linter
	@echo "$(BLUE)Running linter...$(NC)"
	forge fmt --check

update: ## Update dependencies
	@echo "$(BLUE)Updating dependencies...$(NC)"
	forge update
	@echo "$(GREEN)✓ Dependencies updated$(NC)"

env-check: ## Check if .env is configured
	@echo "$(BLUE)Checking environment configuration...$(NC)"
	@if [ ! -f .env ]; then \
		echo "$(RED)Error: .env file not found$(NC)"; \
		echo "$(YELLOW)Run: cp .env.example .env$(NC)"; \
		exit 1; \
	fi
	@if [ -z "$(PRIVATE_KEY)" ]; then \
		echo "$(RED)Warning: PRIVATE_KEY not set$(NC)"; \
	else \
		echo "$(GREEN)✓ PRIVATE_KEY configured$(NC)"; \
	fi
	@if [ -z "$(SEPOLIA_RPC_URL)" ]; then \
		echo "$(YELLOW)Warning: SEPOLIA_RPC_URL not set$(NC)"; \
	else \
		echo "$(GREEN)✓ SEPOLIA_RPC_URL configured$(NC)"; \
	fi
	@echo "$(GREEN)✓ Environment check complete$(NC)"

setup: ## Initial setup (install + build + env check)
	@echo "$(BLUE)Running initial setup...$(NC)"
	@$(MAKE) install
	@$(MAKE) build
	@$(MAKE) env-check
	@echo "$(GREEN)✓ Setup complete$(NC)"
	@echo ""
	@echo "$(BLUE)Next steps:$(NC)"
	@echo "  1. Copy .env.example to .env and configure"
	@echo "  2. Run 'make deploy-local' to test locally"
	@echo "  3. Run 'make deploy-sepolia' to deploy to testnet"

##@ Documentation

docs: ## Generate and serve documentation
	@echo "$(BLUE)Generating documentation...$(NC)"
	forge doc --serve

size: ## Show contract sizes
	@echo "$(BLUE)Contract sizes:$(NC)"
	@forge build --sizes

##@ Quick Deploy Presets

quick-local: build ## Quick local deployment with sample data
	@echo "$(BLUE)Quick local deployment...$(NC)"
	@ROOM_NAME="Test DAO" ROOM_DESCRIPTION="Test voting room" $(MAKE) deploy-local

quick-sepolia: env-check build ## Quick Sepolia deployment with sample data
	@echo "$(BLUE)Quick Sepolia deployment...$(NC)"
	@ROOM_NAME="Production DAO" ROOM_DESCRIPTION="DAO voting room" $(MAKE) deploy-sepolia

