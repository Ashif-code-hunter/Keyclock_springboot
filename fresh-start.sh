#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Fresh Start for JWT Authentication Demo ===${NC}"
echo -e "${BLUE}This script will clean everything and start from scratch${NC}"
echo ""

# Run cleanup script
echo -e "${BLUE}Running cleanup script...${NC}"
./cleanup.sh

# Run JWT demo
echo -e "${BLUE}Starting JWT demo...${NC}"
./run-jwt-demo.sh
