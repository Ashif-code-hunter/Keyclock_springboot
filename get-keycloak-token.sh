#!/bin/bash

# This script demonstrates how to get a token directly from Keycloak
# using the Resource Owner Password Credentials grant type

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Keycloak configuration
KEYCLOAK_URL="http://localhost:8090"
REALM="hello-world-realm"
CLIENT_ID="hello-world-app"
CLIENT_SECRET="2ViDixIfk7DcnivhFWbrf3Q36ClB9tN4"
USERNAME="testuser"
PASSWORD="password"

# Token endpoint URL
TOKEN_URL="${KEYCLOAK_URL}/realms/${REALM}/protocol/openid-connect/token"

echo -e "${BLUE}=== Keycloak Token Request ===${NC}"
echo -e "Keycloak URL: ${KEYCLOAK_URL}"
echo -e "Realm: ${REALM}"
echo -e "Client ID: ${CLIENT_ID}"
echo -e "Username: ${USERNAME}"
echo ""

echo -e "${BLUE}Requesting token from Keycloak...${NC}"
echo -e "POST ${TOKEN_URL}"
echo ""

# Make the token request
response=$(curl -s -X POST \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "grant_type=password" \
  -d "client_id=${CLIENT_ID}" \
  -d "client_secret=${CLIENT_SECRET}" \
  -d "username=${USERNAME}" \
  -d "password=${PASSWORD}" \
  "${TOKEN_URL}")

# Check if the request was successful
if echo "$response" | grep -q "access_token"; then
  echo -e "${GREEN}Success! Token received.${NC}"
  
  # Extract token parts
  access_token=$(echo "$response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
  refresh_token=$(echo "$response" | grep -o '"refresh_token":"[^"]*' | sed 's/"refresh_token":"//')
  id_token=$(echo "$response" | grep -o '"id_token":"[^"]*' | sed 's/"id_token":"//')
  expires_in=$(echo "$response" | grep -o '"expires_in":[^,]*' | sed 's/"expires_in"://')
  
  echo -e "${YELLOW}Access Token:${NC} ${access_token:0:40}... (truncated)"
  echo -e "${YELLOW}Token Type:${NC} Bearer"
  echo -e "${YELLOW}Expires In:${NC} ${expires_in} seconds"
  echo ""
  
  # Show how to use the token
  echo -e "${BLUE}=== How to Use This Token ===${NC}"
  echo -e "Include it in the Authorization header of your API requests:"
  echo -e "${YELLOW}curl -H \"Authorization: Bearer ${access_token:0:40}...\" http://localhost:8080/api/v1/greetings${NC}"
  echo ""
  
  # Decode token to show payload
  echo -e "${BLUE}=== Token Information ===${NC}"
  echo -e "To decode this token and see its contents, visit: ${YELLOW}https://jwt.io${NC}"
  echo -e "Or use the following command:"
  echo -e "${YELLOW}echo '${access_token}' | cut -d '.' -f 2 | base64 -d 2>/dev/null | json_pp${NC}"
  
  # Try to decode the token if jq is available
  if command -v base64 &> /dev/null && command -v json_pp &> /dev/null; then
    echo ""
    echo -e "${BLUE}=== Decoded Token Payload ===${NC}"
    echo "${access_token}" | cut -d '.' -f 2 | base64 -d 2>/dev/null | json_pp
  fi
  
else
  echo -e "${RED}Failed to get token.${NC}"
  echo -e "Response: ${response}"
fi
