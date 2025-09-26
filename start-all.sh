#!/bin/bash

set -e  # Exit on error

echo "=== Starting All Components ==="
echo "1. Starting Keycloak"
echo "2. Setting up Keycloak"
echo "3. Starting Spring Boot application (which includes the frontend UI)"
echo ""

# Make scripts executable
chmod +x setup-keycloak.sh run-dev.sh

# Start everything using the run-dev.sh script
./run-dev.sh

# The script will:
# 1. Start Keycloak in Docker
# 2. Set up Keycloak with realm, client, roles, and users
# 3. Start the Spring Boot application with the frontend UI
