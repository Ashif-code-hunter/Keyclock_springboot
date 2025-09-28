# Authentication Flow Diagram
```mermaid
sequenceDiagram
    participant User
    participant Browser
    participant Frontend as Frontend (JavaScript)
    participant Backend as Backend (Spring Boot)
    participant Keycloak as Keycloak (OAuth2/OIDC Server)
    
    %% Initial page load
    User->>Browser: Access application
    Browser->>Backend: GET / (index page)
    Backend->>Browser: Return index.html with JS
    Browser->>Frontend: Load JavaScript
    
    %% Login flow with PKCE
    User->>Frontend: Click Login
    Frontend->>Backend: Redirect to /oauth2/authorization/keycloak
    
    %% PKCE Authorization Request
    Note over Backend: PkceAuthorizationRequestResolver generates code_verifier and code_challenge
    Backend->>Keycloak: Authorization Request with code_challenge
    Keycloak->>Browser: Redirect to login page
    User->>Keycloak: Enter credentials
    Keycloak->>Backend: Redirect with authorization code
    
    %% Token Exchange with PKCE
    Note over Backend: CustomOAuth2TokenClient exchanges code for tokens
    Backend->>Keycloak: POST /token with code and code_verifier
    Keycloak->>Backend: Return access_token, refresh_token
    
    %% Store token and redirect
    Note over Backend: Store tokens in OAuth2AuthorizedClient
    Backend->>Browser: Redirect to home page with session cookie
    
    %% API calls with token
    User->>Frontend: Click "Get Token Info"
    Frontend->>Backend: GET /api/v1/token/info
    
    %% Token info endpoint
    Backend->>Backend: Get token from OAuth2AuthorizedClient
    Backend->>Browser: Return token info and set JWT cookie
    Frontend->>User: Display token info
    
    %% Protected API calls
    User->>Frontend: Click "Get Greeting"
    Frontend->>Backend: GET /api/v1/greetings with Authorization header
    Backend->>Backend: Validate JWT token
    Backend->>Frontend: Return greeting data
    Frontend->>User: Display greeting
    
    %% Admin-only endpoint
    User->>Frontend: Click "Get Admin Greeting"
    Frontend->>Backend: GET /api/v1/greetings/admin with Authorization header
    Note over Backend: Check if user has admin role
    alt User has admin role
        Backend->>Frontend: Return admin greeting
        Frontend->>User: Display admin greeting
    else User doesn't have admin role
        Backend->>Frontend: Return 403 Forbidden
        Frontend->>User: Display error message
    end
```
## Authentication Flow Explanation
### 1. Initial Authentication Flow
1. User accesses the application in their browser
2. The browser loads the frontend JavaScript application
3. When the user clicks login, they are redirected to `/oauth2/authorization/keycloak`

### 2. PKCE Enhanced Security
1. The `PkceAuthorizationRequestResolver` generates a `code_verifier` and `code_challenge`
2. The `code_challenge` is sent with the authorization request to Keycloak
3. The `code_verifier` is stored in the session for later use

### 3. OAuth2 Authorization Code Flow
1. User authenticates with Keycloak and authorizes the application
2. Keycloak redirects back to the application with an authorization code
3. The `CustomOAuth2TokenClient` exchanges the code for tokens, including the `code_verifier` in the request
4. Tokens (access token, refresh token) are stored in the OAuth2AuthorizedClient

### 4. Token Management
1. The access token is stored in a cookie via the `/api/v1/token/info` endpoint
2. Frontend can retrieve the token info and use it for API calls
3. Token is sent in the Authorization header for protected API calls

### 5. Authorization
1. Protected endpoints require authentication
2. Admin endpoints require the "admin" role
3. Role information is extracted from the JWT token by the `KeycloakRoleConverter`

### 6. Security Features

1. PKCE (Proof Key for Code Exchange) protects against authorization code interception attacks
2. JWT tokens are validated using the Keycloak public key
