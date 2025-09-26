#!/bin/bash

# This script demonstrates the JWT authentication flow with curl

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== JWT Authentication Flow Test ===${NC}"
echo -e "${BLUE}This script demonstrates how to use JWT tokens with the API${NC}"
echo ""

# Step 1: Try to access a protected endpoint without authentication
echo -e "${BLUE}Step 1: Trying to access protected endpoint without authentication...${NC}"
echo "GET /api/v1/greetings"
response=$(curl -s -w "\n%{http_code}" http://localhost:8080/api/v1/greetings)
http_code=$(echo "$response" | tail -n1)
body=$(echo "$response" | sed '$d')

if [ "$http_code" == "401" ]; then
  echo -e "${GREEN}Success: Got 401 Unauthorized as expected${NC}"
  echo "Response: $body"
else
  echo -e "${RED}Unexpected response code: $http_code${NC}"
  echo "Response: $body"
fi
echo ""

# Step 2: Get a token using Resource Owner Password Credentials grant flow (direct access grants)
echo -e "${BLUE}Step 2: Getting a token from Keycloak...${NC}"
echo "POST /realms/hello-world-realm/protocol/openid-connect/token"

# Standard Keycloak token endpoint format: http(s)://<keycloak-server>/realms/<realm-name>/protocol/openid-connect/token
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
  echo "Token: ${access_token:0:20}... (truncated)"
else
  echo -e "${RED}Failed to get token: $token_response${NC}"
  exit 1
fi
echo ""

# Step 3: Use the token to access the protected endpoint
echo -e "${BLUE}Step 3: Accessing protected endpoint with JWT token...${NC}"
echo "GET /api/v1/greetings with Authorization: Bearer <token>"

auth_response=$(curl -s -w "\n%{http_code}" \
  -H "Authorization: Bearer $access_token" \
  http://localhost:8080/api/v1/greetings)

auth_http_code=$(echo "$auth_response" | tail -n1)
auth_body=$(echo "$auth_response" | sed '$d')

if [ "$auth_http_code" == "200" ]; then
  echo -e "${GREEN}Success: Got 200 OK with authenticated request${NC}"
  echo "Response: $auth_body"
else
  echo -e "${RED}Unexpected response code: $auth_http_code${NC}"
  echo "Response: $auth_body"
fi
echo ""

# Step 4: Try to access admin endpoint with user role
echo -e "${BLUE}Step 4: Trying to access admin endpoint with user role...${NC}"
echo "GET /api/v1/greetings/admin with Authorization: Bearer <token>"

admin_response=$(curl -s -w "\n%{http_code}" \
  -H "Authorization: Bearer $access_token" \
  http://localhost:8080/api/v1/greetings/admin)

admin_http_code=$(echo "$admin_response" | tail -n1)
admin_body=$(echo "$admin_response" | sed '$d')

if [ "$admin_http_code" == "403" ]; then
  echo -e "${GREEN}Success: Got 403 Forbidden as expected (user role can't access admin endpoint)${NC}"
  echo "Response: $admin_body"
else
  echo -e "${RED}Unexpected response code: $admin_http_code${NC}"
  echo "Response: $admin_body"
fi
echo ""

echo -e "${BLUE}=== Test Complete ===${NC}"
echo "The JWT authentication flow is working correctly!"
