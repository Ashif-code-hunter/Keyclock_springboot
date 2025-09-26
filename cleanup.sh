#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Cleaning up JWT Authentication Demo ===${NC}"
echo ""

# Step 1: Stop any running Spring Boot application
echo -e "${BLUE}Step 1: Stopping any running Spring Boot application...${NC}"
if pgrep -f "java.*hello-world-app" > /dev/null; then
  pkill -f "java.*hello-world-app"
  echo -e "${GREEN}Spring Boot application stopped.${NC}"
else
  echo -e "${YELLOW}No Spring Boot application running.${NC}"
fi
echo ""

# Step 2: Stop and remove Docker containers
echo -e "${BLUE}Step 2: Stopping and removing Docker containers...${NC}"
if docker ps -a | grep -q keycloak; then
  docker-compose down
  echo -e "${GREEN}Docker containers stopped and removed.${NC}"
else
  echo -e "${YELLOW}No Docker containers found.${NC}"
fi
echo ""

# Step 3: Remove build artifacts
echo -e "${BLUE}Step 3: Removing build artifacts...${NC}"
if [ -d "build" ]; then
  rm -rf build
  echo -e "${GREEN}Build directory removed.${NC}"
else
  echo -e "${YELLOW}No build directory found.${NC}"
fi

if [ -d ".gradle" ]; then
  rm -rf .gradle
  echo -e "${GREEN}.gradle directory removed.${NC}"
else
  echo -e "${YELLOW}No .gradle directory found.${NC}"
fi

# Clean logs directory
if [ -d "logs" ]; then
  echo -e "${BLUE}Cleaning logs directory...${NC}"
  rm -rf logs/*
  echo -e "${GREEN}Logs directory cleaned.${NC}"
else
  echo -e "${YELLOW}No logs directory found.${NC}"
  mkdir -p logs
  echo -e "${GREEN}Logs directory created.${NC}"
fi
echo ""

# Step 4: Clean Gradle cache
echo -e "${BLUE}Step 4: Cleaning Gradle cache...${NC}"
./gradlew clean --no-daemon
echo -e "${GREEN}Gradle cache cleaned.${NC}"
echo ""

echo -e "${GREEN}=== Cleanup Complete ===${NC}"
echo -e "You can now run ${BLUE}./run-jwt-demo.sh${NC} for a fresh start."
echo ""

# Optional: Run the JWT demo
if [ "$1" == "--run" ]; then
  echo -e "${BLUE}Starting JWT demo...${NC}"
  ./run-jwt-demo.sh
fi
