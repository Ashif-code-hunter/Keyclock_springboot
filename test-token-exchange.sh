#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Testing Token Exchange with Keycloak ===${NC}"
echo ""

# Get the authorization code from the user
if [ -z "$1" ]; then
  echo -e "${YELLOW}Please provide the authorization code from the redirect URL.${NC}"
  echo -e "Example: ./test-token-exchange.sh 48e67347-bb5c-4101-ad2c-b8bbd2e5621a.26e54df6-7381-45d0-8d58-315265fa756a.0005ceaa-b24a-4331-ae1d-859524e98734"
  exit 1
fi

AUTH_CODE=$1
CLIENT_ID="hello-world-app"
CLIENT_SECRET="ACMxFnxi6vVJgr4bXPho7ZfFp7vpe6cp"
REDIRECT_URI="http://localhost:8080/login/oauth2/code/keycloak"
TOKEN_ENDPOINT="http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token"

echo -e "${BLUE}Step 1: Exchanging authorization code for token...${NC}"
echo -e "Authorization Code: ${AUTH_CODE:0:20}... (truncated)"
echo -e "Client ID: $CLIENT_ID"
echo -e "Redirect URI: $REDIRECT_URI"
echo -e "Token Endpoint: $TOKEN_ENDPOINT"
echo ""

# Create Basic Auth header
AUTH_HEADER=$(echo -n "$CLIENT_ID:$CLIENT_SECRET" | base64)

# Exchange the authorization code for a token
TOKEN_RESPONSE=$(curl -s -X POST \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -H "Authorization: Basic $AUTH_HEADER" \
  -d "grant_type=authorization_code" \
  -d "code=$AUTH_CODE" \
  -d "redirect_uri=$REDIRECT_URI" \
  "$TOKEN_ENDPOINT")

# Check if we got a token
if echo "$TOKEN_RESPONSE" | grep -q "access_token"; then
  echo -e "${GREEN}Success: Got access token from Keycloak${NC}"
  ACCESS_TOKEN=$(echo "$TOKEN_RESPONSE" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
  echo -e "Token: ${ACCESS_TOKEN:0:20}... (truncated)"
  
  # Extract token details
  EXPIRES_IN=$(echo "$TOKEN_RESPONSE" | grep -o '"expires_in":[0-9]*' | sed 's/"expires_in"://')
  REFRESH_TOKEN=$(echo "$TOKEN_RESPONSE" | grep -o '"refresh_token":"[^"]*' | sed 's/"refresh_token":"//')
  
  echo -e "Expires in: $EXPIRES_IN seconds"
  echo -e "Refresh token: ${REFRESH_TOKEN:0:20}... (truncated)"
  echo ""
  
  # Step 2: Use the token to access the protected endpoint
  echo -e "${BLUE}Step 2: Accessing protected endpoint with JWT token...${NC}"
  echo -e "GET /api/v1/greetings with Authorization: Bearer <token>"
  
  AUTH_RESPONSE=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: Bearer $ACCESS_TOKEN" \
    http://localhost:8080/api/v1/greetings)
  
  AUTH_HTTP_CODE=$(echo "$AUTH_RESPONSE" | tail -n1)
  AUTH_BODY=$(echo "$AUTH_RESPONSE" | sed '$d')
  
  if [ "$AUTH_HTTP_CODE" == "200" ]; then
    echo -e "${GREEN}Success: Got 200 OK with authenticated request${NC}"
    echo -e "Response: $AUTH_BODY"
  else
    echo -e "${RED}Unexpected response code: $AUTH_HTTP_CODE${NC}"
    echo -e "Response: $AUTH_BODY"
  fi
else
  echo -e "${RED}Failed to get token: $TOKEN_RESPONSE${NC}"
  exit 1
fi

echo ""
echo -e "${BLUE}=== Test Complete ===${NC}"
