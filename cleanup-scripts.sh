#!/bin/bash

# This script removes redundant shell scripts that have been consolidated
# into test-all.sh and run-app.sh

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Cleaning up redundant scripts ===${NC}"
echo ""

# List of scripts to remove
SCRIPTS_TO_REMOVE=(
  "run-dev.sh"
  "run-all.sh"
  "start-all.sh"
  "test-auth-flow.sh"
  "test-client-credentials.sh"
  "test-jwt-flow.sh"
  "test-keycloak-token.sh"
  "test-token-exchange.sh"
  "get-keycloak-token.sh"
  "run-with-env.sh"
)

# Remove each script
for script in "${SCRIPTS_TO_REMOVE[@]}"; do
  if [ -f "$script" ]; then
    echo -e "${YELLOW}Removing $script...${NC}"
    rm "$script"
    echo -e "${GREEN}Removed $script${NC}"
  else
    echo -e "${RED}$script not found, skipping...${NC}"
  fi
done

echo ""
echo -e "${GREEN}Cleanup complete!${NC}"
echo -e "${BLUE}The following scripts have been consolidated:${NC}"
echo -e "- All test scripts have been consolidated into ${GREEN}test-all.sh${NC}"
echo -e "- All run scripts have been consolidated into ${GREEN}run-app.sh${NC}"
echo ""
echo -e "${YELLOW}You can now use:${NC}"
echo -e "- ${GREEN}./run-app.sh${NC} to start the application"
echo -e "- ${GREEN}./test-all.sh${NC} to run tests"
echo ""
echo -e "${YELLOW}Note: This cleanup script can be deleted after use.${NC}"
