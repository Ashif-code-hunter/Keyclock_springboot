# JWT Authentication with Keycloak and Spring Boot

This project demonstrates a complete JWT authentication workflow using Spring Boot and Keycloak.

## Overview

The application showcases:

1. User authentication with Keycloak
2. JWT token issuance and validation
3. Role-based access control
4. Secure API endpoints

## Prerequisites

- Java 17+
- Docker and Docker Compose
- Bash shell (for running scripts)

## Quick Start

### 1. Start the Application

For a fresh start (recommended for first run or after issues):

```bash
./fresh-start.sh
```

This script will:
- Clean up any existing processes and build artifacts
- Start Keycloak in a Docker container
- Configure Keycloak with a realm, client, and test users
- Start the Spring Boot application

For a regular start (if you've already set up everything):

```bash
./run-jwt-demo.sh
```

### 2. Access the Application

Open your browser and navigate to:
```
http://localhost:8080/user-page
```

### 3. Authentication Flow

1. Click the "Login with Keycloak" button
2. Enter the following credentials:
   - Username: `testuser`
   - Password: `password`
3. After successful login, you'll be redirected back to the user page
4. Click "Get Token Info" to retrieve your JWT token
5. Click "Get Greeting (Protected)" to test the protected API
6. View your JWT token by clicking the "Show/Hide Token" button

## API Endpoints

- `GET /api/v1/health` - Public health check endpoint
- `GET /api/v1/token/info` - Get information about the current user's token
- `GET /api/v1/greetings` - Protected endpoint that requires authentication
- `GET /api/v1/greetings/admin` - Protected endpoint that requires the admin role

## Keycloak Configuration

- **URL**: http://localhost:8090
- **Realm**: hello-world-realm
- **Client ID**: hello-world-app
- **Client Secret**: ACMxFnxi6vVJgr4bXPho7ZfFp7vpe6cp

## Test Users

- Regular User:
  - Username: `testuser`
  - Password: `password`
  - Roles: `user`

- Admin User:
  - Username: `adminuser`
  - Password: `password`
  - Roles: `admin`, `user`

## Token Endpoint

The Keycloak token endpoint is:
```text
http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token
```

## Testing Scripts

### Test JWT Flow

```bash
./test-jwt-flow.sh
```

This script tests the complete JWT authentication flow:

1. Attempts to access a protected endpoint without a token
2. Obtains a token from Keycloak
3. Uses the token to access the protected endpoint

### Test Keycloak Token

```bash
./test-keycloak-token.sh
```

This script tests the Keycloak token endpoint directly:
1. Attempts to get a token using the password grant
2. If successful, uses the token to access the protected endpoint

## Troubleshooting

### Clean Start

If you encounter any issues with the application, try a clean start:

```bash
./cleanup.sh
```

This script will:
- Stop any running Spring Boot application
- Stop and remove Docker containers
- Remove build artifacts
- Clean Gradle cache

After cleanup, you can start fresh with `./run-jwt-demo.sh`

### 401 Unauthorized

If you receive a 401 Unauthorized error:
1. Check if you are authenticated
2. Try getting a new token by clicking "Get Token Info"
3. Ensure the token is included in the API request

### Invalid Client or Invalid Client Credentials

If you see this error:
1. Verify that the client ID and client secret are correct
2. Check that the client has the necessary permissions in Keycloak
3. Ensure the client authentication method is properly configured

### 401 Unauthorized During Token Exchange

If you see a 401 error during the token exchange:

```text
HTTP POST http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token
Response 401 UNAUTHORIZED
```

This is likely due to missing client authentication. The application uses a custom OAuth2 token client that properly includes the client credentials in the token request. You can test the token exchange directly using the provided script:

```bash
./test-token-exchange.sh <authorization-code>
```

Where `<authorization-code>` is the code from the redirect URL after login.

### Invalid User Credentials

If you see this error:
1. Verify that the username and password are correct
2. Check that the user exists and is enabled in Keycloak

## References

- [Spring Security OAuth2 Documentation](https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html)
- [Keycloak Documentation](https://www.keycloak.org/documentation)
- [JWT.io](https://jwt.io/) - Useful for decoding and verifying JWT tokens
