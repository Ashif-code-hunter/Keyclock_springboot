#!/bin/bash

# Make sure scripts are executable
chmod +x setup-keycloak.sh

# Start Docker Compose
echo "Starting Docker Compose..."
docker-compose up -d

# Wait for Keycloak to be ready and set it up
echo "Setting up Keycloak..."
./setup-keycloak.sh

# Build the application
echo "Building the application..."
./gradlew build -x test

# Run the application
echo "Running the application..."
./gradlew bootRun --args='--spring.profiles.active=docker'

# The application is now running and accessible at http://localhost:8080
