#!/bin/bash

# Consolidated run script for JWT authentication demo


# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Load configuration from .env file
if [ -f ".env" ]; then
  echo -e "${BLUE}Loading configuration from .env file...${NC}"
  source .env
  KEYCLOAK_ENDPOINT="${KEYCLOAK_URL}/realms/${KEYCLOAK_REALM}/protocol/openid-connect/token"
  CLIENT_SECRET="${KEYCLOAK_CLIENT_SECRET}"
else
  echo -e "${YELLOW}Warning: .env file not found. Using default configuration.${NC}"
  KEYCLOAK_ENDPOINT="http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token"
  CLIENT_SECRET="<configured in .env file>"
fi

# Function to print section header
section() {
  echo ""
  echo -e "${BLUE}=== $1 ===${NC}"
  echo ""
}

# Function to check if Docker is running
check_docker() {
  if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}Docker is not running. Please start Docker and try again.${NC}"
    exit 1
  fi
}

# Function to start Keycloak
start_keycloak() {
  # Check if Keycloak is already running
  if docker ps | grep -q keycloak; then
    echo -e "${GREEN}Keycloak is already running.${NC}"
  else
    echo -e "${BLUE}Starting Keycloak...${NC}"
    docker-compose up -d keycloak
    
    # Wait for Keycloak to be ready
    echo -e "${BLUE}Waiting for Keycloak to be ready...${NC}"
    until curl -s http://localhost:8090/health/ready > /dev/null; do
      echo "Keycloak is not ready yet. Waiting..."
      sleep 5
    done
    echo -e "${GREEN}Keycloak is ready!${NC}"
    
    # Set up Keycloak
    echo -e "${BLUE}Setting up Keycloak...${NC}"
    ./setup-keycloak.sh
  fi
}

# Function to start Spring Boot application
start_spring_boot() {
  # Kill any running Spring Boot application
  pkill -f "java.*hello-world-app" > /dev/null 2>&1
  
  # Run the Spring Boot application
  echo -e "${BLUE}Starting Spring Boot application...${NC}"
  
  # Pass environment variables to the Spring Boot application
  export KEYCLOAK_URL KEYCLOAK_REALM KEYCLOAK_CLIENT_ID KEYCLOAK_CLIENT_SECRET APP_BASE_URL
  
  # Print environment variables for debugging
  echo "Using environment variables:"
  echo "KEYCLOAK_URL=$KEYCLOAK_URL"
  echo "KEYCLOAK_REALM=$KEYCLOAK_REALM"
  echo "KEYCLOAK_CLIENT_ID=$KEYCLOAK_CLIENT_ID"
  echo "KEYCLOAK_CLIENT_SECRET=${KEYCLOAK_CLIENT_SECRET:0:5}...(truncated)"
  echo "APP_BASE_URL=$APP_BASE_URL"
  
  # Use the JAVA_TOOL_OPTIONS environment variable to pass system properties to the JVM
  export JAVA_TOOL_OPTIONS="-DKEYCLOAK_URL=$KEYCLOAK_URL -DKEYCLOAK_REALM=$KEYCLOAK_REALM -DKEYCLOAK_CLIENT_ID=$KEYCLOAK_CLIENT_ID -DKEYCLOAK_CLIENT_SECRET=$KEYCLOAK_CLIENT_SECRET -DAPP_BASE_URL=$APP_BASE_URL"
  
  # Run the application with the specified profile
  ./gradlew bootRun --args="--spring.profiles.active=$1" &
  APP_PID=$!
  
  # Wait for the application to start
  echo -e "${BLUE}Waiting for Spring Boot application to start...${NC}"
  until curl -s http://localhost:8080/api/v1/health > /dev/null; do
    echo "Application is not ready yet. Waiting..."
    sleep 2
  done
  
  echo -e "${GREEN}Application is ready!${NC}"
  return $APP_PID
}

# Function to show application info
show_app_info() {
  echo ""
  echo -e "${GREEN}=== JWT Authentication Demo is running ===${NC}"
  echo -e "Keycloak Admin Console: ${BLUE}http://localhost:8090/admin/${NC} (admin/admin)"
  echo -e "Application: ${BLUE}http://localhost:8080/${NC}"
  echo -e "Test Users:"
  echo -e "  - Regular user: ${BLUE}testuser / password${NC}"
  echo -e "  - Admin user: ${BLUE}adminuser / password${NC}"
  echo ""
  echo -e "${BLUE}=== Authentication Flow ===${NC}"
  echo -e "1. Open ${BLUE}http://localhost:8080/user-page${NC} in your browser"
  echo -e "2. Click the 'Login with Keycloak' button"
  echo -e "3. Enter credentials: ${BLUE}testuser / password${NC}"
  echo -e "4. After login, click 'Get Token Info' to retrieve your token"
  echo -e "5. Then click 'Get Greeting (Protected)' to test the protected API"
  echo -e "6. View your JWT token by clicking the 'Show/Hide Token' button"
  echo ""
  echo -e "${BLUE}=== API Endpoints ===${NC}"
  echo -e "- Public: ${BLUE}http://localhost:8080/api/v1/health${NC}"
  echo -e "- Protected: ${BLUE}http://localhost:8080/api/v1/greetings${NC} (requires authentication)"
  echo -e "- Admin only: ${BLUE}http://localhost:8080/api/v1/greetings/admin${NC} (requires admin role)"
  echo -e "- Client credentials: ${BLUE}http://localhost:8080/api/v1/token/client-credentials${NC}"
  echo ""
  echo -e "${BLUE}=== Token Endpoint ===${NC}"
  echo -e "${BLUE}${KEYCLOAK_ENDPOINT}${NC}"
  echo -e "${BLUE}Client Secret: ${CLIENT_SECRET}${NC}"
  echo ""
  echo -e "${YELLOW}Press Ctrl+C to stop the application${NC}"
}

# Main menu
show_menu() {
  section "JWT Authentication Demo"
  echo "1. Start Everything (Keycloak + Spring Boot)"
  echo "2. Start Keycloak Only"
  echo "3. Start Spring Boot Only (requires Keycloak running)"
  echo "4. Fresh Start (clean everything and start from scratch)"
  echo "5. Run Tests"
  echo "0. Exit"
  echo ""
  read -p "Enter your choice: " choice
  
  case $choice in
    1) start_all ;;
    2) start_keycloak_only ;;
    3) start_spring_boot_only ;;
    4) fresh_start ;;
    5) run_tests ;;
    0) exit 0 ;;
    *) echo -e "${RED}Invalid choice${NC}"; show_menu ;;
  esac
}

# Option 1: Start Everything
start_all() {
  section "Starting All Components"
  
  # Make sure scripts are executable
  chmod +x setup-keycloak.sh
  
  # Check if Docker is running
  check_docker
  
  # Start Keycloak
  start_keycloak
  
  # Start Spring Boot
  start_spring_boot "docker"
  APP_PID=$?
  
  # Show application info
  show_app_info
  
  # Wait for the application to be stopped
  wait $APP_PID
  
  # Return to menu
  show_menu
}

# Option 2: Start Keycloak Only
start_keycloak_only() {
  section "Starting Keycloak Only"
  
  # Make sure scripts are executable
  chmod +x setup-keycloak.sh
  
  # Check if Docker is running
  check_docker
  
  # Start Keycloak
  start_keycloak
  
  echo -e "${GREEN}Keycloak is running at http://localhost:8090${NC}"
  echo -e "${GREEN}Admin console: http://localhost:8090/admin/ (admin/admin)${NC}"
  echo -e "${YELLOW}Press Enter to return to the menu...${NC}"
  read
  
  # Return to menu
  show_menu
}

# Option 3: Start Spring Boot Only
start_spring_boot_only() {
  section "Starting Spring Boot Only"
  
  # Check if Keycloak is running
  if ! curl -s http://localhost:8090/health/ready > /dev/null; then
    echo -e "${RED}Keycloak is not running. Please start Keycloak first.${NC}"
    echo -e "${YELLOW}Press Enter to return to the menu...${NC}"
    read
    show_menu
    return
  fi
  
  # Start Spring Boot
  start_spring_boot "docker"
  APP_PID=$?
  
  # Show application info
  show_app_info
  
  # Wait for the application to be stopped
  wait $APP_PID
  
  # Return to menu
  show_menu
}

# Option 4: Fresh Start
fresh_start() {
  section "Fresh Start"
  
  # Run cleanup script
  echo -e "${BLUE}Running cleanup script...${NC}"
  ./cleanup.sh
  
  # Start everything
  start_all
}

# Option 5: Run Tests
run_tests() {
  section "Running Tests"
  
  # Make sure test script is executable
  chmod +x test-all.sh
  
  # Run the test script
  ./test-all.sh
  
  # Return to menu
  show_menu
}

# Make sure scripts are executable
chmod +x setup-keycloak.sh test-all.sh cleanup.sh

# Start the script
section "JWT Authentication Demo"
echo -e "This script provides a unified interface to run the JWT authentication demo."
echo -e "Choose an option from the menu below to get started."
echo ""

show_menu
