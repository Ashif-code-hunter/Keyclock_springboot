#!/bin/bash

# Consolidated test script for JWT authentication demo
# This script combines all testing functionality into a single file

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
  
  # Set variables from .env
  CLIENT_ID="${KEYCLOAK_CLIENT_ID}"
  CLIENT_SECRET="${KEYCLOAK_CLIENT_SECRET}"
  USERNAME="${KEYCLOAK_USERNAME}"
  PASSWORD="${KEYCLOAK_PASSWORD}"
  TOKEN_ENDPOINT="${KEYCLOAK_URL}/realms/${KEYCLOAK_REALM}/protocol/openid-connect/token"
  APP_URL="${APP_BASE_URL}"
else
  echo -e "${YELLOW}Warning: .env file not found. Using default configuration.${NC}"
  # Fallback configuration
  CLIENT_ID="hello-world-app"
  CLIENT_SECRET="REPLACE_WITH_YOUR_SECRET"
  echo -e "${YELLOW}WARNING: Using placeholder client secret. Set KEYCLOAK_CLIENT_SECRET in .env file.${NC}"
  USERNAME="testuser"
  PASSWORD="password"
  TOKEN_ENDPOINT="http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token"
  APP_URL="http://localhost:8080"
fi

# Function to print section header
section() {
  echo ""
  echo -e "${BLUE}=== $1 ===${NC}"
  echo ""
}

# Function to check if application is running
check_app_running() {
  echo -e "${BLUE}Checking if the application is running...${NC}"
  if curl -s ${APP_URL}/api/v1/health > /dev/null; then
    echo -e "${GREEN}Application is running.${NC}"
    return 0
  else
    echo -e "${RED}Application is not running. Please start it first.${NC}"
    return 1
  fi
}

# Main menu
show_menu() {
  section "JWT Authentication Test Menu"
  echo "1. Test Basic Authentication Flow"
  echo "2. Test JWT Flow"
  echo "3. Test Client Credentials Flow"
  echo "4. Test Direct Token Acquisition from Keycloak"
  echo "5. Test Token Exchange"
  echo "6. Run All Tests"
  echo "0. Exit"
  echo ""
  read -p "Enter your choice: " choice
  
  case $choice in
    1) test_auth_flow ;;
    2) test_jwt_flow ;;
    3) test_client_credentials ;;
    4) test_keycloak_token ;;
    5) test_token_exchange ;;
    6) run_all_tests ;;
    0) exit 0 ;;
    *) echo -e "${RED}Invalid choice${NC}"; show_menu ;;
  esac
}

# Test 1: Basic Authentication Flow
test_auth_flow() {
  section "Testing Authentication Flow"
  
  # Check if app is running
  check_app_running || return 1
  
  # Step 1: Access the user page
  echo -e "${BLUE}Step 1: Accessing the user page...${NC}"
  user_page_response=$(curl -s -w "\n%{http_code}" ${APP_URL}/user-page)
  user_page_body=$(echo "$user_page_response" | sed '$d')
  user_page_code=$(echo "$user_page_response" | tail -n1)
  
  if [ "$user_page_code" == "200" ]; then
    echo -e "${GREEN}User page is accessible (HTTP 200).${NC}"
    echo -e "The user page should show login instructions for unauthenticated users."
  else
    echo -e "${RED}Failed to access user page: HTTP $user_page_code${NC}"
    echo "$user_page_body"
    return 1
  fi
  
  # Step 2: Try to get token info without authentication
  echo -e "${BLUE}Step 2: Getting token info without authentication...${NC}"
  token_info_response=$(curl -s -w "\n%{http_code}" ${APP_URL}/api/v1/token/info)
  token_info_body=$(echo "$token_info_response" | sed '$d')
  token_info_code=$(echo "$token_info_response" | tail -n1)
  
  if [ "$token_info_code" == "200" ]; then
    echo -e "${GREEN}Token info endpoint is accessible (HTTP 200).${NC}"
    echo -e "Response should indicate that user is not authenticated:"
    echo "$token_info_body" | grep -o '"authenticated":false'
  else
    echo -e "${RED}Failed to access token info: HTTP $token_info_code${NC}"
    echo "$token_info_body"
    return 1
  fi
  
  # Step 3: Try to access protected greeting API without token
  echo -e "${BLUE}Step 3: Accessing protected greeting API without token...${NC}"
  greeting_response=$(curl -s -w "\n%{http_code}" ${APP_URL}/api/v1/greetings)
  greeting_body=$(echo "$greeting_response" | sed '$d')
  greeting_code=$(echo "$greeting_response" | tail -n1)
  
  if [ "$greeting_code" == "401" ]; then
    echo -e "${GREEN}Greeting API correctly returns 401 Unauthorized without token.${NC}"
  else
    echo -e "${YELLOW}Unexpected response from greeting API: HTTP $greeting_code${NC}"
    echo "$greeting_body"
  fi
  
  echo -e "${GREEN}Authentication flow test completed successfully.${NC}"
  echo -e "${BLUE}To complete the full authentication flow:${NC}"
  echo -e "1. Open ${GREEN}${APP_URL}/user-page${NC} in your browser"
  echo -e "2. Click the 'Login with Keycloak' button"
  echo -e "3. Enter credentials: ${GREEN}${USERNAME} / ${PASSWORD}${NC}"
  echo -e "4. After login, click 'Get Token Info' to retrieve your token"
  echo -e "5. Then click 'Get Greeting (Protected)' to test the protected API"
  
  read -p "Press Enter to continue..."
  show_menu
}

# Test 2: JWT Flow
test_jwt_flow() {
  section "Testing JWT Authentication Flow"
  
  # Step 1: Try to access a protected endpoint without authentication
  echo -e "${BLUE}Step 1: Trying to access protected endpoint without authentication...${NC}"
  echo "GET ${APP_URL}/api/v1/greetings"
  response=$(curl -s -w "\n%{http_code}" ${APP_URL}/api/v1/greetings)
  http_code=$(echo "$response" | tail -n1)
  body=$(echo "$response" | sed '$d')
  
  if [ "$http_code" == "401" ]; then
    echo -e "${GREEN}Success: Got 401 Unauthorized as expected${NC}"
    echo "Response: $body"
  else
    echo -e "${RED}Unexpected response code: $http_code${NC}"
    echo "Response: $body"
  fi
  
  # Step 2: Get a token using Resource Owner Password Credentials grant flow
  echo -e "${BLUE}Step 2: Getting a token from Keycloak...${NC}"
  echo "POST ${TOKEN_ENDPOINT}"
  
  token_response=$(curl -s -X POST \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "client_id=${CLIENT_ID}" \
    -d "client_secret=${CLIENT_SECRET}" \
    -d "grant_type=password" \
    -d "username=${USERNAME}" \
    -d "password=${PASSWORD}" \
    "${TOKEN_ENDPOINT}")
  
  # Check if we got a token
  if echo "$token_response" | grep -q "access_token"; then
    echo -e "${GREEN}Success: Got access token from Keycloak${NC}"
    access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
    echo "Token: ${access_token:0:20}... (truncated)"
  else
    echo -e "${RED}Failed to get token: $token_response${NC}"
    read -p "Press Enter to continue..."
    show_menu
    return 1
  fi
  
  # Step 3: Use the token to access the protected endpoint
  echo -e "${BLUE}Step 3: Accessing protected endpoint with JWT token...${NC}"
  echo "GET /api/v1/greetings with Authorization: Bearer <token>"
  
  auth_response=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: Bearer $access_token" \
    ${APP_URL}/api/v1/greetings)
  
  auth_http_code=$(echo "$auth_response" | tail -n1)
  auth_body=$(echo "$auth_response" | sed '$d')
  
  if [ "$auth_http_code" == "200" ]; then
    echo -e "${GREEN}Success: Got 200 OK with authenticated request${NC}"
    echo "Response: $auth_body"
  else
    echo -e "${RED}Unexpected response code: $auth_http_code${NC}"
    echo "Response: $auth_body"
  fi
  
  # Step 4: Try to access admin endpoint with user role
  echo -e "${BLUE}Step 4: Trying to access admin endpoint with user role...${NC}"
  echo "GET /api/v1/greetings/admin with Authorization: Bearer <token>"
  
  admin_response=$(curl -s -w "\n%{http_code}" \
    -H "Authorization: Bearer $access_token" \
    ${APP_URL}/api/v1/greetings/admin)
  
  admin_http_code=$(echo "$admin_response" | tail -n1)
  admin_body=$(echo "$admin_response" | sed '$d')
  
  if [ "$admin_http_code" == "403" ]; then
    echo -e "${GREEN}Success: Got 403 Forbidden as expected (user role can't access admin endpoint)${NC}"
    echo "Response: $admin_body"
  else
    echo -e "${RED}Unexpected response code: $admin_http_code${NC}"
    echo "Response: $admin_body"
  fi
  
  echo -e "${GREEN}JWT flow test completed successfully!${NC}"
  read -p "Press Enter to continue..."
  show_menu
}

# Test 3: Client Credentials Flow
test_client_credentials() {
  section "Testing Client Credentials Flow"
  
  # Step 1: Try to access the greeting API without a token
  echo -e "${BLUE}Step 1: Accessing API without token...${NC}"
  echo "GET ${APP_URL}/api/v1/greetings"
  
  response=$(curl -s -w "\n%{http_code}" ${APP_URL}/api/v1/greetings)
  body=$(echo "$response" | sed '$d')
  http_code=$(echo "$response" | tail -n1)
  
  if [ "$http_code" == "401" ]; then
    echo -e "${GREEN}Success: Got 401 Unauthorized as expected${NC}"
    echo "Response: $body"
  else
    echo -e "${RED}Unexpected response code: $http_code${NC}"
    echo "Response: $body"
  fi
  
  # Step 2: Get a token using client credentials flow
  echo -e "${BLUE}Step 2: Getting a token using client credentials flow...${NC}"
  echo "POST ${APP_URL}/api/v1/token/client-credentials"
  
  token_response=$(curl -s -X POST \
    ${APP_URL}/api/v1/token/client-credentials)
  
  # Check if we got a token
  if echo "$token_response" | grep -q "access_token"; then
    echo -e "${GREEN}Success: Got token response${NC}"
    
    # Extract the access token
    access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
    
    echo "Token received (truncated): ${access_token:0:40}..."
    
    # Step 3: Use the token to access the greeting API
    echo -e "${BLUE}Step 3: Accessing API with token...${NC}"
    echo "GET ${APP_URL}/api/v1/greetings"
    
    api_response=$(curl -s -w "\n%{http_code}" \
      -H "Authorization: Bearer $access_token" \
      ${APP_URL}/api/v1/greetings)
    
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
  
  echo -e "${GREEN}Client credentials flow test completed.${NC}"
  read -p "Press Enter to continue..."
  show_menu
}

# Test 4: Direct Token Acquisition from Keycloak
test_keycloak_token() {
  section "Testing Direct Token Acquisition from Keycloak"
  
  # Test the token endpoint directly
  echo -e "${BLUE}Testing token endpoint with password grant...${NC}"
  echo -e "POST ${TOKEN_ENDPOINT}"
  
  # Try with the correct endpoint
  token_response=$(curl -s -X POST \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -d "client_id=${CLIENT_ID}" \
    -d "client_secret=${CLIENT_SECRET}" \
    -d "grant_type=password" \
    -d "username=${USERNAME}" \
    -d "password=${PASSWORD}" \
    "${TOKEN_ENDPOINT}")
  
  # Check if we got a token
  if echo "$token_response" | grep -q "access_token"; then
    echo -e "${GREEN}Success: Got access token from Keycloak${NC}"
    access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
    echo "Token: ${access_token:0:40}... (truncated)"
    echo ""
    
    # Test the greeting API with the token
    echo -e "${BLUE}Testing greeting API with token...${NC}"
    echo -e "GET ${APP_URL}/api/v1/greetings"
    
    api_response=$(curl -s -w "\n%{http_code}" \
      -H "Authorization: Bearer $access_token" \
      "${APP_URL}/api/v1/greetings")
    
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
    AUTH_TOKEN_ENDPOINT="${KEYCLOAK_URL}/auth/realms/${KEYCLOAK_REALM}/protocol/openid-connect/token"
    echo -e "POST ${AUTH_TOKEN_ENDPOINT}"
    
    token_response=$(curl -s -X POST \
      -H "Content-Type: application/x-www-form-urlencoded" \
      -d "client_id=${CLIENT_ID}" \
      -d "client_secret=${CLIENT_SECRET}" \
      -d "grant_type=password" \
      -d "username=${USERNAME}" \
      -d "password=${PASSWORD}" \
      "${AUTH_TOKEN_ENDPOINT}")
    
    if echo "$token_response" | grep -q "access_token"; then
      echo -e "${GREEN}Success with /auth prefix: Got access token from Keycloak${NC}"
      echo -e "${YELLOW}Please update your application to use the /auth prefix in the token endpoint${NC}"
    else
      echo -e "${RED}Failed with /auth prefix as well: $token_response${NC}"
    fi
  fi
  
  echo -e "${GREEN}Keycloak token test completed.${NC}"
  read -p "Press Enter to continue..."
  show_menu
}

# Test 5: Token Exchange
test_token_exchange() {
  section "Testing Token Exchange"
  
  # Get the authorization code from the user
  echo -e "${YELLOW}This test requires an authorization code from the redirect URL.${NC}"
  echo -e "${YELLOW}To get an authorization code:${NC}"
  echo -e "1. Open ${APP_URL}/oauth2/authorization/keycloak in your browser"
  echo -e "2. Login with your credentials"
  echo -e "3. When redirected, copy the 'code' parameter from the URL"
  echo -e "Example URL: ${APP_URL}/login/oauth2/code/keycloak?state=abc123&code=xyz789"
  echo -e "In this example, 'xyz789' is the authorization code"
  echo ""
  read -p "Enter the authorization code (or press Enter to skip this test): " AUTH_CODE
  
  if [ -z "$AUTH_CODE" ]; then
    echo -e "${YELLOW}Skipping token exchange test.${NC}"
    read -p "Press Enter to continue..."
    show_menu
    return
  fi
  
  echo -e "${BLUE}Step 1: Exchanging authorization code for token...${NC}"
  echo -e "Authorization Code: ${AUTH_CODE:0:20}... (truncated)"
  echo -e "Client ID: $CLIENT_ID"
  echo -e "Redirect URI: ${APP_URL}/login/oauth2/code/keycloak"
  echo -e "Token Endpoint: $TOKEN_ENDPOINT"
  echo ""
  
  # Create Basic Auth header
  AUTH_HEADER=$(echo -n "$CLIENT_ID:$CLIENT_SECRET" | base64)
  
  # Exchange code for token
  token_response=$(curl -s -X POST \
    -H "Content-Type: application/x-www-form-urlencoded" \
    -H "Authorization: Basic $AUTH_HEADER" \
    -d "grant_type=authorization_code" \
    -d "code=$AUTH_CODE" \
    -d "redirect_uri=${APP_URL}/login/oauth2/code/keycloak" \
    "$TOKEN_ENDPOINT")
  
  # Check if we got a token
  if echo "$token_response" | grep -q "access_token"; then
    echo -e "${GREEN}Success: Got access token from Keycloak${NC}"
    access_token=$(echo "$token_response" | grep -o '"access_token":"[^"]*' | sed 's/"access_token":"//')
    echo "Token: ${access_token:0:40}... (truncated)"
    
    # Test the greeting API with the token
    echo -e "${BLUE}Testing greeting API with token...${NC}"
    echo -e "GET ${APP_URL}/api/v1/greetings"
    
    api_response=$(curl -s -w "\n%{http_code}" \
      -H "Authorization: Bearer $access_token" \
      "${APP_URL}/api/v1/greetings")
    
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
    echo -e "${RED}Failed to exchange code for token: $token_response${NC}"
  fi
  
  echo -e "${GREEN}Token exchange test completed.${NC}"
  read -p "Press Enter to continue..."
  show_menu
}

# Run all tests
run_all_tests() {
  section "Running All Tests"
  
  test_auth_flow
  test_jwt_flow
  test_client_credentials
  test_keycloak_token
  
  echo -e "${GREEN}All tests completed.${NC}"
  read -p "Press Enter to continue..."
  show_menu
}

# Start the script
section "JWT Authentication Testing Suite"
echo -e "This script provides comprehensive testing for the JWT authentication demo."
echo -e "Make sure the application and Keycloak are running before proceeding."
echo ""

# Check if app is running
if check_app_running; then
  show_menu
else
  echo -e "${RED}Please start the application before running tests.${NC}"
  echo -e "You can use the run-app.sh script to start the application."
  exit 1
fi
