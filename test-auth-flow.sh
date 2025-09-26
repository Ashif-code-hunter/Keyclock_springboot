#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Testing Authentication Flow ===${NC}"
echo ""

# Step 1: Check if the application is running
echo -e "${BLUE}Step 1: Checking if the application is running...${NC}"
if curl -s http://localhost:8080/api/v1/health > /dev/null; then
  echo -e "${GREEN}Application is running.${NC}"
else
  echo -e "${RED}Application is not running. Please start it first.${NC}"
  exit 1
fi
echo ""

# Step 2: Access the user page
echo -e "${BLUE}Step 2: Accessing the user page...${NC}"
user_page_response=$(curl -s -w "\n%{http_code}" http://localhost:8080/user-page)
user_page_body=$(echo "$user_page_response" | sed '$d')
user_page_code=$(echo "$user_page_response" | tail -n1)

if [ "$user_page_code" == "200" ]; then
  echo -e "${GREEN}User page is accessible (HTTP 200).${NC}"
  echo -e "The user page should show login instructions for unauthenticated users."
else
  echo -e "${RED}Failed to access user page: HTTP $user_page_code${NC}"
  echo "$user_page_body"
  exit 1
fi
echo ""

# Step 3: Try to get token info without authentication
echo -e "${BLUE}Step 3: Getting token info without authentication...${NC}"
token_info_response=$(curl -s -w "\n%{http_code}" http://localhost:8080/api/v1/token/info)
token_info_body=$(echo "$token_info_response" | sed '$d')
token_info_code=$(echo "$token_info_response" | tail -n1)

if [ "$token_info_code" == "200" ]; then
  echo -e "${GREEN}Token info endpoint is accessible (HTTP 200).${NC}"
  echo -e "Response should indicate that user is not authenticated:"
  echo "$token_info_body" | grep -o '"authenticated":false'
else
  echo -e "${RED}Failed to access token info: HTTP $token_info_code${NC}"
  echo "$token_info_body"
  exit 1
fi
echo ""

# Step 4: Try to access protected greeting API without token
echo -e "${BLUE}Step 4: Accessing protected greeting API without token...${NC}"
greeting_response=$(curl -s -w "\n%{http_code}" http://localhost:8080/api/v1/greetings)
greeting_body=$(echo "$greeting_response" | sed '$d')
greeting_code=$(echo "$greeting_response" | tail -n1)

if [ "$greeting_code" == "401" ]; then
  echo -e "${GREEN}Greeting API correctly returns 401 Unauthorized without token.${NC}"
else
  echo -e "${YELLOW}Unexpected response from greeting API: HTTP $greeting_code${NC}"
  echo "$greeting_body"
fi
echo ""

# Step 5: Get client credentials token
echo -e "${BLUE}Step 5: Getting a token using client credentials...${NC}"
client_token_response=$(curl -s -X POST http://localhost:8080/api/v1/token/client-credentials)

if echo "$client_token_response" | grep -q "access_token"; then
  echo -e "${GREEN}Successfully obtained client credentials token.${NC}"
  client_token=$(echo "$client_token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
  echo -e "Token received (truncated): ${client_token:0:40}..."
else
  echo -e "${YELLOW}Failed to get client credentials token.${NC}"
  echo "$client_token_response"
  echo -e "${YELLOW}This is expected if client credentials are not properly configured.${NC}"
  echo -e "${YELLOW}Continuing with the test...${NC}"
fi
echo ""

echo -e "${BLUE}=== Authentication Flow Test Complete ===${NC}"
echo ""
echo -e "${BLUE}To complete the full authentication flow:${NC}"
echo -e "1. Open ${GREEN}http://localhost:8080/user-page${NC} in your browser"
echo -e "2. Click the 'Login with Keycloak' button"
echo -e "3. Enter credentials: ${GREEN}testuser / password${NC}"
echo -e "4. After login, click 'Get Token Info' to retrieve your token"
echo -e "5. Then click 'Get Greeting (Protected)' to test the protected API"
echo ""
echo -e "${YELLOW}Note: The browser flow cannot be fully automated with a script${NC}"
echo -e "${YELLOW}as it requires user interaction with the login form.${NC}"
