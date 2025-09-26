#!/bin/bash

set -e  # Exit on error

# Make sure scripts are executable
chmod +x setup-keycloak.sh

# Check if Keycloak is already running
if docker ps | grep -q keycloak; then
    echo "Keycloak is already running."
else
    echo "Starting Keycloak in Docker..."
    docker-compose up -d keycloak
    
    # Wait for Keycloak to be ready
    echo "Waiting for Keycloak to be ready..."
    until curl -s http://localhost:8090/health/ready > /dev/null; do
        echo "Keycloak is not ready yet. Waiting..."
        sleep 5
    done
    echo "Keycloak is ready!"
    
    # Set up Keycloak
    echo "Setting up Keycloak..."
    ./setup-keycloak.sh
fi

# Update application-docker.yml to use localhost instead of container name
echo "Updating application configuration..."
sed -i '' 's/http:\/\/keycloak:8080/http:\/\/localhost:8090/g' src/main/resources/application-docker.yml

# Run the Spring Boot application locally
echo "Running the Spring Boot application locally..."
echo "The application will be accessible at http://localhost:8080"
echo "Keycloak admin console is at http://localhost:8090/admin/ (admin/admin)"
echo "Test users: testuser/password (user role), adminuser/password (admin role)"
./gradlew bootRun --args='--spring.profiles.active=docker'
