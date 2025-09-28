package com.example.helloworld.security;

import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.*;
import org.springframework.security.oauth2.client.endpoint.OAuth2AccessTokenResponseClient;
import org.springframework.security.oauth2.client.endpoint.OAuth2AuthorizationCodeGrantRequest;
import org.springframework.security.oauth2.client.endpoint.OAuth2AuthorizationCodeGrantRequestEntityConverter;
import org.springframework.security.oauth2.core.endpoint.OAuth2AccessTokenResponse;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestTemplate;

import java.util.Base64;
import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.springframework.security.oauth2.core.OAuth2AccessToken;

/**
 * Custom OAuth2 token client that handles the token exchange with Keycloak.
 * 
 * This class implements OAuth2AccessTokenResponseClient to provide a custom implementation
 * for exchanging an authorization code for an access token. The default implementation
 * in Spring Security OAuth2 doesn't properly handle client authentication for some
 * Keycloak configurations, so this custom implementation ensures that:
 * 
 * 1. Client credentials (client_id and client_secret) are included in the request body
 * 2. PKCE (Proof Key for Code Exchange) parameters are properly included
 * 3. All required parameters for the token exchange are present
 * 4. Proper error handling and logging are implemented
 * 
 * This is particularly important for Keycloak, which requires specific parameters
 * in the token request to properly authenticate the client.
 */
@Slf4j
@Component
public class CustomOAuth2TokenClient implements OAuth2AccessTokenResponseClient<OAuth2AuthorizationCodeGrantRequest> {

    @Value("${spring.security.oauth2.client.registration.keycloak.client-id}")
    private String clientId;
    
    @Value("${spring.security.oauth2.client.registration.keycloak.client-secret}")
    private String clientSecret;
    
    private final RestTemplate restTemplate = new RestTemplate();
    private final OAuth2AuthorizationCodeGrantRequestEntityConverter requestEntityConverter = 
            new OAuth2AuthorizationCodeGrantRequestEntityConverter();
    
    /**
     * Gets an OAuth2 access token response by exchanging an authorization code for an access token.
     * 
     * This method implements the OAuth2 authorization code grant flow by:
     * 1. Extracting the authorization code and redirect URI from the request
     * 2. Creating a properly formatted token request with all required parameters
     * 3. Including PKCE code_verifier if it was used in the authorization request
     * 4. Sending the request to the Keycloak token endpoint
     * 5. Processing the response and converting it to an OAuth2AccessTokenResponse
     * 
     * @param authorizationCodeGrantRequest The authorization code grant request containing
     *                                     the authorization code and other parameters
     * @return An OAuth2AccessTokenResponse containing the access token, refresh token,
     *         token type, expiration, and other parameters from the token response
     * @throws RuntimeException if the token exchange fails
     */
    @Override
    public OAuth2AccessTokenResponse getTokenResponse(OAuth2AuthorizationCodeGrantRequest authorizationCodeGrantRequest) {
        // Log the request details
        log.debug("Processing OAuth2 authorization code grant request");
        log.debug("Client ID: {}", clientId);
        log.debug("Token URI: {}", authorizationCodeGrantRequest.getClientRegistration().getProviderDetails().getTokenUri());
        
        // Get the authorization code from the request
        String authorizationCode = authorizationCodeGrantRequest.getAuthorizationExchange()
                .getAuthorizationResponse().getCode();
        String redirectUri = authorizationCodeGrantRequest.getAuthorizationExchange()
                .getAuthorizationRequest().getRedirectUri();
        
        log.debug("Authorization code: {}", authorizationCode.substring(0, 10) + "...");
        log.debug("Redirect URI: {}", redirectUri);
        
        // Create headers
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.APPLICATION_FORM_URLENCODED);
        
        // Create the request body with all required parameters
        MultiValueMap<String, String> body = new LinkedMultiValueMap<>();
        body.add("grant_type", "authorization_code");
        body.add("code", authorizationCode);
        body.add("redirect_uri", redirectUri);
        body.add("client_id", clientId);
        body.add("client_secret", clientSecret);
        
        // Add PKCE code_verifier if available in the authorization request
        Map<String, Object> additionalParameters = authorizationCodeGrantRequest.getAuthorizationExchange()
                .getAuthorizationRequest().getAdditionalParameters();
        if (additionalParameters.containsKey("code_verifier")) {
            body.add("code_verifier", additionalParameters.get("code_verifier").toString());
            log.debug("Added PKCE code_verifier to token request");
        }
        
        // Log the request details (masking sensitive information)
        log.debug("Token request headers: {}", headers.entrySet().stream()
                .collect(Collectors.toMap(e -> e.getKey(), e -> e.getValue())));
        log.debug("Token request body: grant_type={}, code={}, redirect_uri={}, client_id={}, client_secret={}", 
                "authorization_code", "[MASKED]", redirectUri, clientId, "[MASKED]");
        
        if (additionalParameters.containsKey("code_verifier")) {
            log.debug("PKCE code_verifier included: true (masked)");
        }
        
        // Create the request entity
        HttpEntity<MultiValueMap<String, String>> requestEntity = new HttpEntity<>(body, headers);
        
        // Make the request to the token endpoint
        String tokenUri = authorizationCodeGrantRequest.getClientRegistration().getProviderDetails().getTokenUri();
        
        try {
            ResponseEntity<Map> response = restTemplate.exchange(
                    tokenUri,
                    HttpMethod.POST,
                    requestEntity,
                    Map.class);
            
            log.debug("Token response status: {}", response.getStatusCode());
            
            // Convert the response to OAuth2AccessTokenResponse
            Map<String, Object> tokenResponse = response.getBody();
            
            // Log success (masking sensitive information)
            log.info("Successfully obtained access token", tokenResponse.toString());
            
            return OAuth2AccessTokenResponse.withToken(tokenResponse.get("access_token").toString())
                    .tokenType(OAuth2AccessToken.TokenType.BEARER)
                    .expiresIn(Long.parseLong(tokenResponse.get("expires_in").toString()))
                    .refreshToken(tokenResponse.getOrDefault("refresh_token", "").toString())
                    .scopes(extractScopes(tokenResponse))
                    .additionalParameters(tokenResponse)
                    .build();
        } catch (Exception e) {
            log.error("Error exchanging authorization code for token: {}", e.getMessage());
            throw e;
        }
    }
    
    /**
     * Extracts the OAuth2 scopes from the token response.
     * 
     * OAuth2 scopes are returned as a space-delimited string in the token response.
     * This method converts that string into a Set of individual scope strings.
     * 
     * @param tokenResponse The token response map from the OAuth2 server
     * @return A Set of scope strings, or an empty set if no scopes were returned
     */
    private Set<String> extractScopes(Map<String, Object> tokenResponse) {
        String scopeString = (String) tokenResponse.getOrDefault("scope", "");
        if (scopeString.isEmpty()) {
            return Collections.emptySet();
        }
        return java.util.Arrays.stream(scopeString.split(" "))
                .collect(Collectors.toSet());
    }
}
