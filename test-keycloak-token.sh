#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Testing Keycloak Token Endpoint ===${NC}"
echo ""

# Test the token endpoint directly
echo -e "${BLUE}Testing token endpoint with password grant...${NC}"
echo -e "POST /realms/hello-world-realm/protocol/openid-connect/token"

# Try with the correct endpoint
token_response=$(curl -s -X POST \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "client_id=hello-world-app" \
  -d "client_secret=ACMxFnxi6vVJgr4bXPho7ZfFp7vpe6cp" \
  -d "grant_type=password" \
  -d "username=testuser" \
  -d "password=password" \
  "http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token")

# Check if we got a token
if echo "$token_response" | grep -q "access_token"; then
  echo -e "${GREEN}Success: Got access token from Keycloak${NC}"
  access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
  echo "Token: ${access_token:0:40}... (truncated)"
  echo ""
  
  # Test the greeting API with the token
  echo -e "${BLUE}Testing greeting API with token...${NC}"
  echo -e "GET /api/v1/greetings"
  
  api_response=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: Bearer $access_token" \
    "http://localhost:8080/api/v1/greetings")
  
  api_body=$(echo "$api_response" | sed '$d')
  api_http_code=$(echo "$api_response" | tail -n1)
  
  if [ "$api_http_code" == "200" ]; then
    echo -e "${GREEN}Success: API call succeeded${NC}"
    echo "Response: $api_body"
  else
    echo -e "${RED}API call failed with status: $api_http_code${NC}"
    echo "Response: $api_body"
  fi
else
  echo -e "${RED}Failed to get token: $token_response${NC}"
  
  # Try with the /auth prefix to see if that works
  echo -e "${YELLOW}Trying with /auth prefix...${NC}"
  token_response=$(curl -s -X POST \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "client_id=hello-world-app" \
    -d "client_secret=ACMxFnxi6vVJgr4bXPho7ZfFp7vpe6cp" \
    -d "grant_type=password" \
    -d "username=testuser" \
    -d "password=password" \
    "http://localhost:8090/auth/realms/hello-world-realm/protocol/openid-connect/token")
  
  if echo "$token_response" | grep -q "access_token"; then
    echo -e "${GREEN}Success with /auth prefix: Got access token from Keycloak${NC}"
    echo -e "${YELLOW}Please update your application to use the /auth prefix in the token endpoint${NC}"
  else
    echo -e "${RED}Failed with /auth prefix as well: $token_response${NC}"
  fi
fi

echo ""
echo -e "${BLUE}=== Test Complete ===${NC}"
