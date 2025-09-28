# Configuration Guide

This document explains how to configure the Hello World application using environment variables.

## Environment Variables

The application uses the following environment variables:

| Variable | Description | Default Value |
|----------|-------------|---------------|
| `KEYCLOAK_URL` | The base URL of the Keycloak server | `http://localhost:8090` |
| `KEYCLOAK_REALM` | The Keycloak realm name | `hello-world-realm` |
| `KEYCLOAK_CLIENT_ID` | The client ID for the application | `hello-world-app` |
| `KEYCLOAK_CLIENT_SECRET` | The client secret for the application | `REPLACE_WITH_YOUR_SECRET` |
| `KEYCLOAK_USERNAME` | The default username for testing | `testuser` |
| `KEYCLOAK_PASSWORD` | The default password for testing | `password` |
| `APP_BASE_URL` | The base URL of the application | `http://localhost:8080` |

## Using .env File

The application supports loading configuration from a `.env` file. Create a file named `.env` in the root directory of the project with the following content:

```bash
# Keycloak Configuration
KEYCLOAK_URL=http://localhost:8090
KEYCLOAK_REALM=hello-world-realm
KEYCLOAK_CLIENT_ID=hello-world-app
KEYCLOAK_CLIENT_SECRET=your_client_secret_here
KEYCLOAK_USERNAME=testuser
KEYCLOAK_PASSWORD=password

# Application Configuration
APP_BASE_URL=http://localhost:8080
```

## Using the Configuration

### In Scripts

Shell scripts source the `.env` file if available:

```bash
if [ -f ".env" ]; then
  source .env
  CLIENT_ID="${KEYCLOAK_CLIENT_ID}"
  CLIENT_SECRET="${KEYCLOAK_CLIENT_SECRET}"
else
  # Fallback configuration
  CLIENT_ID="hello-world-app"
  CLIENT_SECRET="REPLACE_WITH_YOUR_SECRET"
  echo "WARNING: Using placeholder client secret. Set KEYCLOAK_CLIENT_SECRET in .env file."
fi
```

### In Spring Boot Application

Spring Boot automatically resolves environment variables in configuration files using the `${VAR:default}` syntax.

## Setting Up for Development

1. Copy the example `.env.example` file to `.env`
2. Modify the values as needed for your local environment
3. Run the application using the provided script:

```bash
./run-with-env.sh
```

This script will:

- Load the environment variables from the `.env` file
- Pass them to the Spring Boot application
- Start the application with the correct configuration

Alternatively, you can use the regular scripts, which have also been updated to use the `.env` file:

```bash
./run-jwt-demo.sh
```

## Setting Up for Production

In production environments:

1. Set environment variables through your deployment platform
2. Consider using a secrets manager for sensitive values
3. Never use default values in production
