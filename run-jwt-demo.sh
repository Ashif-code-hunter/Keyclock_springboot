#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== JWT Authentication Demo ===${NC}"
echo -e "${BLUE}This script will start Keycloak and the Spring Boot application${NC}"
echo ""

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
  echo -e "${YELLOW}Docker is not running. Please start Docker and try again.${NC}"
  exit 1
fi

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

# Kill any running Spring Boot application
pkill -f "java.*hello-world-app" > /dev/null 2>&1

# Run the Spring Boot application
echo -e "${BLUE}Starting Spring Boot application...${NC}"
./gradlew bootRun --args='--spring.profiles.active=docker' &
APP_PID=$!

# Wait for the application to start
echo -e "${BLUE}Waiting for Spring Boot application to start...${NC}"
until curl -s http://localhost:8080/api/v1/health > /dev/null; do
  echo "Application is not ready yet. Waiting..."
  sleep 2
done

echo -e "${GREEN}Application is ready!${NC}"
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
echo -e "${BLUE}http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token${NC}"
echo -e "${BLUE}Client Secret: ACMxFnxi6vVJgr4bXPho7ZfFp7vpe6cp${NC}"
echo ""
echo -e "${YELLOW}Press Ctrl+C to stop the application${NC}"

# Wait for the application to be stopped
wait $APP_PID
