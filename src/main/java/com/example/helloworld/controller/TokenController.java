package com.example.helloworld.controller;

import com.example.helloworld.util.CookieUtil;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.ApplicationContext;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClient;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClientService;
import org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken;
import org.springframework.security.oauth2.core.user.OAuth2User;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestTemplate;

import java.util.HashMap;
import java.util.Map;

/**
 * Controller for token-related operations in the JWT authentication demo.
 * 
 * This controller provides endpoints for:
 * 1. Getting information about the current user's token
 * 2. Obtaining a token using the client credentials flow
 * 
 * The token endpoints are used by the frontend to get access tokens for API calls
 * and by service-to-service communication using the client credentials flow.
 */
@Slf4j
@RestController
@RequestMapping("/api/v1/token")
@RequiredArgsConstructor
public class TokenController {

    /**
     * Application context used to get beans dynamically
     */
    @Autowired
    private ApplicationContext applicationContext;
    
    /**
     * Utility for managing JWT cookies
     */
    @Autowired
    private CookieUtil cookieUtil;
    
    /**
     * Keycloak token endpoint URI injected from application properties
     */
    @Value("${spring.security.oauth2.client.provider.keycloak.token-uri}")
    private String tokenUri;
    
    /**
     * Client ID for the application
     */
    @Value("${spring.security.oauth2.client.registration.keycloak.client-id}")
    private String clientId;
    
    /**
     * Client secret for the application
     */
    @Value("${spring.security.oauth2.client.registration.keycloak.client-secret}")
    private String clientSecret;
    
    /**
     * RestTemplate for making HTTP requests to the token endpoint
     */
    private final RestTemplate restTemplate = new RestTemplate();

    /**
     * Endpoint to get the current user's token information.
     * This is useful for the frontend to get the access token for API calls.
     * 
     * @param request The HTTP request
     * @param response The HTTP response where the token cookie will be set
     * @return ResponseEntity containing token information
     */
    @GetMapping("/info")
    public ResponseEntity<Map<String, Object>> getTokenInfo(HttpServletRequest request, HttpServletResponse response) {
        // Get authentication from security context
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        boolean isAuthenticated = authentication != null && authentication.isAuthenticated() && 
                                 !(authentication instanceof AnonymousAuthenticationToken);
        
        Map<String, Object> tokenInfo = new HashMap<>();
        
        if (isAuthenticated && authentication instanceof OAuth2AuthenticationToken) {
            OAuth2AuthenticationToken oauthToken = (OAuth2AuthenticationToken) authentication;
            
            try {
                // Get the OAuth2 authorized client
                OAuth2AuthorizedClientService clientService = 
                        applicationContext.getBean(OAuth2AuthorizedClientService.class);
                OAuth2AuthorizedClient authorizedClient = clientService.loadAuthorizedClient(
                        oauthToken.getAuthorizedClientRegistrationId(), 
                        oauthToken.getName());
                
                if (authorizedClient != null && authorizedClient.getAccessToken() != null) {
                    // Get user details from authentication
                    OAuth2User oauth2User = oauthToken.getPrincipal();
                    String username = oauth2User.getAttribute("preferred_username");
                    
                    log.info("Token info requested by authenticated user: {}", (String)username);
                    
                    // Get the access token
                    String accessTokenValue = authorizedClient.getAccessToken().getTokenValue();
                    long expiresIn = authorizedClient.getAccessToken().getExpiresAt().getEpochSecond() 
                            - System.currentTimeMillis() / 1000;
                    
                    // Save the token in a cookie
                    cookieUtil.addCookie(response, CookieUtil.JWT_TOKEN_COOKIE_NAME, accessTokenValue, (int)expiresIn);
                    log.info("JWT token saved in cookie for user: {}", username);
                    
                    // Add token details to response
                    tokenInfo.put("access_token", accessTokenValue);
                    tokenInfo.put("token_type", "Bearer");
                    tokenInfo.put("expires_in", expiresIn);
                    
                    // Add user details
                    tokenInfo.put("username", username);
                    tokenInfo.put("name", oauth2User.getAttribute("name"));
                    tokenInfo.put("email", oauth2User.getAttribute("email"));
                    
                    // Add authentication status
                    tokenInfo.put("authenticated", true);
                    tokenInfo.put("hasToken", true);
                    
                    // Add Keycloak endpoints information
                    tokenInfo.put("token_endpoint", tokenUri);
                } else {
                    // User is authenticated but token is not available
                    log.warn("User is authenticated but no valid token found");
                    tokenInfo.put("authenticated", true);
                    tokenInfo.put("hasToken", false);
                    tokenInfo.put("message", "You are authenticated but no valid token was found.");
                    tokenInfo.put("username", oauthToken.getName());
                }
            } catch (Exception e) {
                log.error("Error retrieving token: {}", e.getMessage(), e);
                tokenInfo.put("authenticated", true);
                tokenInfo.put("hasToken", false);
                tokenInfo.put("error", "Error retrieving token: " + e.getMessage());
            }
        } else {
            log.info("Token info requested by unauthenticated user");
            
            // Return information for unauthenticated users
            tokenInfo.put("authenticated", false);
            tokenInfo.put("hasToken", false);
            tokenInfo.put("message", "You are not authenticated.");
            tokenInfo.put("token_endpoint", tokenUri);
        }
        
        return ResponseEntity.ok(tokenInfo);
    }
    
    /**
     * Endpoint to get a token using the client credentials flow.
     * This is useful for service-to-service communication without user interaction.
     * 
     * The client credentials flow is a server-to-server authentication flow where
     * the client (this application) authenticates with the authorization server (Keycloak)
     * using its client ID and client secret to obtain an access token.
     * 
     * @return ResponseEntity containing the token response from Keycloak
     */
    @PostMapping("/client-credentials")
    public ResponseEntity<Map<String, Object>> getClientCredentialsToken() {
        log.info("Client credentials token requested");
        
        try {
            // Prepare headers
            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.APPLICATION_FORM_URLENCODED);
            
            // Prepare request body
            MultiValueMap<String, String> requestBody = new LinkedMultiValueMap<>();
            requestBody.add("grant_type", "client_credentials");
            requestBody.add("client_id", clientId);
            requestBody.add("client_secret", clientSecret);
            
            // Create request entity
            HttpEntity<MultiValueMap<String, String>> requestEntity = new HttpEntity<>(requestBody, headers);
            
            // Make request to Keycloak token endpoint
            ResponseEntity<Map> response = restTemplate.postForEntity(
                    tokenUri,
                    requestEntity,
                    Map.class
            );
            
            log.info("Client credentials token obtained successfully");
            return ResponseEntity.ok(response.getBody());
        } catch (Exception e) {
            log.error("Error obtaining client credentials token: {}", e.getMessage(), e);
            
            Map<String, Object> errorResponse = new HashMap<>();
            errorResponse.put("error", "invalid_request");
            errorResponse.put("error_description", "Error obtaining client credentials token: " + e.getMessage());
            
            return ResponseEntity.badRequest().body(errorResponse);
        }
    }
}
