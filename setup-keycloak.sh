#!/bin/bash

# Wait for Keycloak to be ready
echo "Waiting for Keycloak to be ready..."
until curl -s http://localhost:8090/health/ready > /dev/null; do
    echo "Keycloak is not ready yet. Waiting..."
    sleep 5
done
echo "Keycloak is ready!"

# Get an admin token
echo "Getting admin token..."
ADMIN_TOKEN=$(curl -s -X POST http://localhost:8090/realms/master/protocol/openid-connect/token \
  -H "Content-Type: application/x-www-form-urlencoded" \
  -d "username=admin" \
  -d "password=admin" \
  -d "grant_type=password" \
  -d "client_id=admin-cli" | jq -r '.access_token')

if [ -z "$ADMIN_TOKEN" ] || [ "$ADMIN_TOKEN" == "null" ]; then
    echo "Failed to get admin token. Exiting."
    exit 1
fi
echo "Admin token obtained successfully."

# Create realm
echo "Creating hello-world-realm..."
curl -s -X POST http://localhost:8090/admin/realms \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "realm": "hello-world-realm",
    "enabled": true,
    "displayName": "Hello World Realm"
  }'
echo "Realm created."

# Create client
echo "Creating client..."
CLIENT_ID=$(curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/clients \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "clientId": "hello-world-app",
    "enabled": true,
    "protocol": "openid-connect",
    "redirectUris": ["http://localhost:8080/*", "http://127.0.0.1:8080/*"],
    "webOrigins": ["http://localhost:8080", "http://127.0.0.1:8080"],
    "publicClient": false,
    "authorizationServicesEnabled": false,
    "serviceAccountsEnabled": true,
    "standardFlowEnabled": true,
    "directAccessGrantsEnabled": true
  }' | jq -r '.id')

if [ -z "$CLIENT_ID" ] || [ "$CLIENT_ID" == "null" ]; then
    # Get client ID if creation didn't return it
    CLIENT_ID=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/clients \
      -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.clientId=="hello-world-app") | .id')
fi

echo "Client created with ID: $CLIENT_ID"

# Get client secret
echo "Getting client secret..."
CLIENT_SECRET=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/clients/$CLIENT_ID/client-secret \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.value')

echo "Client secret: $CLIENT_SECRET"

# Create roles
echo "Creating user role..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/roles \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "user"
  }'

echo "Creating admin role..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/roles \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "admin"
  }'

# Create test user
echo "Creating test user..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/users \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "username": "testuser",
    "email": "testuser@example.com",
    "firstName": "Test",
    "lastName": "User",
    "enabled": true,
    "emailVerified": true,
    "credentials": [
      {
        "type": "password",
        "value": "password",
        "temporary": false
      }
    ]
  }'

# Get user ID
USER_ID=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/users \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.username=="testuser") | .id')

echo "Test user created with ID: $USER_ID"

# Get role ID
USER_ROLE_ID=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/roles \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.name=="user") | .id')

# Assign role to user
echo "Assigning user role to test user..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/users/$USER_ID/role-mappings/realm \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '[{
    "id": "'$USER_ROLE_ID'",
    "name": "user"
  }]'

# Create admin user
echo "Creating admin user..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/users \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "username": "adminuser",
    "email": "adminuser@example.com",
    "firstName": "Admin",
    "lastName": "User",
    "enabled": true,
    "emailVerified": true,
    "credentials": [
      {
        "type": "password",
        "value": "password",
        "temporary": false
      }
    ]
  }'

# Get admin user ID
ADMIN_USER_ID=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/users \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.username=="adminuser") | .id')

echo "Admin user created with ID: $ADMIN_USER_ID"

# Get admin role ID
ADMIN_ROLE_ID=$(curl -s -X GET http://localhost:8090/admin/realms/hello-world-realm/roles \
  -H "Authorization: Bearer $ADMIN_TOKEN" | jq -r '.[] | select(.name=="admin") | .id')

# Assign admin role to admin user
echo "Assigning admin role to admin user..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/users/$ADMIN_USER_ID/role-mappings/realm \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '[{
    "id": "'$ADMIN_ROLE_ID'",
    "name": "admin"
  }]'

# Also assign user role to admin user
echo "Assigning user role to admin user..."
curl -s -X POST http://localhost:8090/admin/realms/hello-world-realm/users/$ADMIN_USER_ID/role-mappings/realm \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '[{
    "id": "'$USER_ROLE_ID'",
    "name": "user"
  }]'

# Update application-docker.yml with client secret
echo "Updating application-docker.yml with client secret..."
sed -i '' "s/your-client-secret-will-go-here/$CLIENT_SECRET/g" src/main/resources/application-docker.yml

echo "Keycloak setup completed successfully!"
echo "Client secret: $CLIENT_SECRET"
echo "Test user: testuser / password"
echo "Admin user: adminuser / password"
