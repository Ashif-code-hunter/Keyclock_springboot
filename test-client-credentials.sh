#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Testing Client Credentials Flow ===${NC}"
echo ""

# Step 1: Try to access the greeting API without a token
echo -e "${BLUE}Step 1: Accessing API without token...${NC}"
echo "GET /api/v1/greetings"

response=$(curl -s -w "\n%{http_code}" http://localhost:8080/api/v1/greetings)
body=$(echo "$response" | sed '$d')
http_code=$(echo "$response" | tail -n1)

if [ "$http_code" == "401" ]; then
  echo -e "${GREEN}Success: Got 401 Unauthorized as expected${NC}"
  echo "Response: $body"
else
  echo -e "${RED}Unexpected response code: $http_code${NC}"
  echo "Response: $body"
fi
echo ""

# Step 2: Get a token using client credentials flow
echo -e "${BLUE}Step 2: Getting a token using client credentials flow...${NC}"
echo "POST /api/v1/token/client-credentials"

token_response=$(curl -s -X POST \
  http://localhost:8080/api/v1/token/client-credentials)

# Check if we got a token
if echo "$token_response" | grep -q "access_token"; then
  echo -e "${GREEN}Success: Got token response${NC}"
  
  # Extract the access token
  access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
  
  echo "Token received (truncated): ${access_token:0:40}..."
  echo ""
  
  # Step 3: Use the token to access the greeting API
  echo -e "${BLUE}Step 3: Accessing API with token...${NC}"
  echo "GET /api/v1/greetings"
  
  api_response=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: Bearer $access_token" \
    http://localhost:8080/api/v1/greetings)
  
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
  echo -e "${RED}Failed to get token${NC}"
  echo "Response: $token_response"
fi

echo ""
echo -e "${BLUE}=== Test Complete ===${NC}"
