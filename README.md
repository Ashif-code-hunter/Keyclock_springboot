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

### 1. Fresh Start and Configuration

For a fresh start (recommended for first run):

```bash
# Start Keycloak only
./run-app.sh
# Select option 2: Start Keycloak Only
```

After Keycloak starts:

1. Access the Keycloak Admin Console at [http://localhost:8090/admin/](http://localhost:8090/admin/) (login with admin/admin)
2. Navigate to Clients > hello-world-app > Credentials tab
3. Copy the Client Secret
4. Open the `.env` file and update the KEYCLOAK_CLIENT_SECRET value:

```bash
# Edit the .env file
nano .env
# Update the client secret
# KEYCLOAK_CLIENT_SECRET=your-client-secret-from-dashboard
```

### 2. Start the Application

After configuring the client secret:

```bash
# Start the full application
./run-app.sh
# Select option 1: Start Everything
```

This script will:

- Start Keycloak in a Docker container (if not already running)
- Configure Keycloak with a realm, client, and test users
- Start the Spring Boot application with the configured client secret

### 3. Access the Application

Open your browser and navigate to:

```
http://localhost:8080
```

### 4. Authentication Flow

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
- **Client Secret**: Configured in `.env` file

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

```
http://localhost:8090/realms/hello-world-realm/protocol/openid-connect/token
```

## Testing Scripts

The application includes a comprehensive testing script that can test all aspects of the authentication flow:

```bash
./test-all.sh
```

This interactive script provides options to test:

1. Basic Authentication Flow - Tests the web-based authentication flow
2. JWT Flow - Tests JWT token acquisition and API access
3. Client Credentials Flow - Tests service-to-service authentication
4. Direct Token Acquisition - Tests direct token acquisition from Keycloak
5. Token Exchange - Tests exchanging authorization codes for tokens

## Troubleshooting

### Client Secret Issues

If you encounter authentication errors:

1. Verify that you've copied the correct client secret from the Keycloak Admin Console
2. Make sure the client secret in the `.env` file matches exactly what's shown in Keycloak
3. Restart the application after updating the `.env` file

### 401 Unauthorized

If you receive a 401 Unauthorized error:

1. Check if you are authenticated
2. Try getting a new token by clicking "Get Token Info"
3. Ensure the token is included in the API request

### Invalid Client or Invalid Client Credentials

If you see this error:

1. Verify that the client ID and client secret are correct
2. Check that the client has the necessary permissions in Keycloak
3. Try regenerating the client secret in Keycloak and updating the `.env` file

### Invalid User Credentials

If you see this error:

1. Verify that the username and password are correct
2. Check that the user exists and is enabled in Keycloak

### Clean Start

If you encounter persistent issues:

```bash
# Clean up everything and start fresh
./cleanup.sh
```

Then follow the fresh start instructions above.

## References

- [Spring Security OAuth2 Documentation](https://docs.spring.io/spring-security/reference/servlet/oauth2/index.html)
- [Keycloak Documentation](https://www.keycloak.org/documentation)
- [JWT.io](https://jwt.io/) - Useful for decoding and verifying JWT tokens
