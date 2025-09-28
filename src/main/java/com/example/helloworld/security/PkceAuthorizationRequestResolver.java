package com.example.helloworld.security;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import org.springframework.beans.factory.annotation.Autowired;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.security.oauth2.client.web.DefaultOAuth2AuthorizationRequestResolver;
import org.springframework.security.oauth2.client.web.OAuth2AuthorizationRequestResolver;
import org.springframework.security.oauth2.core.endpoint.OAuth2AuthorizationRequest;
import org.springframework.stereotype.Component;

import java.util.HashMap;
import java.util.Map;

/**
 * Custom OAuth2 authorization request resolver that adds PKCE (Proof Key for Code Exchange) support.
 * 
 * PKCE is an extension to the OAuth 2.0 Authorization Code flow that provides additional
 * security for public clients by preventing authorization code interception attacks.
 * 
 * This class enhances the default OAuth2 authorization request by:
 * 1. Generating a random code verifier
 * 2. Creating a code challenge using SHA-256 hashing
 * 3. Adding the code_challenge and code_challenge_method parameters to the authorization request
 * 4. Storing the code verifier in the session for later use in the token request
 * 
 * PKCE works by having the client generate a secret code verifier and a derived code challenge.
 * The code challenge is sent with the authorization request, and the code verifier is sent
 * with the token request. The authorization server verifies that the code challenge corresponds
 * to the code verifier, ensuring that only the original client can exchange the authorization code.
 */
@Slf4j
@Component
public class PkceAuthorizationRequestResolver implements OAuth2AuthorizationRequestResolver {

    private OAuth2AuthorizationRequestResolver defaultResolver;
    private PkceUtil pkceUtil;
    
    /**
     * Default constructor for Spring to use for autowiring
     */
    public PkceAuthorizationRequestResolver() {
        // Default constructor for Spring
    }
    
    private static final String PKCE_CODE_VERIFIER_SESSION_ATTR = "pkce_code_verifier";

    /**
     * Constructor that creates a resolver for the given client registration repository.
     * @param clientRegistrationRepository the client registration repository
     */
    public PkceAuthorizationRequestResolver(ClientRegistrationRepository clientRegistrationRepository, PkceUtil pkceUtil) {
        this.defaultResolver = new DefaultOAuth2AuthorizationRequestResolver(
                clientRegistrationRepository, "/oauth2/authorization");
        this.pkceUtil = pkceUtil;
    }
    
    /**
     * Autowired constructor for dependency injection
     * @param clientRegistrationRepository the client registration repository
     * @param pkceUtil the PKCE utility
     */
    @Autowired
    public void init(ClientRegistrationRepository clientRegistrationRepository, PkceUtil pkceUtil) {
        if (this.defaultResolver == null) {
            this.defaultResolver = new DefaultOAuth2AuthorizationRequestResolver(
                    clientRegistrationRepository, "/oauth2/authorization");
            this.pkceUtil = pkceUtil;
        }
    }

    /**
     * Resolves an OAuth2 authorization request from the given HTTP request.
     * 
     * This method delegates to the default resolver and then customizes the request
     * by adding PKCE parameters.
     * 
     * @param request The HTTP request to resolve the authorization request from
     * @return The customized OAuth2 authorization request with PKCE parameters,
     *         or null if the default resolver returns null
     */
    @Override
    public OAuth2AuthorizationRequest resolve(HttpServletRequest request) {
        return customizeAuthorizationRequest(request, defaultResolver.resolve(request));
    }

    /**
     * Resolves an OAuth2 authorization request for the specified client registration ID.
     * 
     * This method delegates to the default resolver and then customizes the request
     * by adding PKCE parameters.
     * 
     * @param request The HTTP request to resolve the authorization request from
     * @param clientRegistrationId The ID of the client registration to resolve the request for
     * @return The customized OAuth2 authorization request with PKCE parameters,
     *         or null if the default resolver returns null
     */
    @Override
    public OAuth2AuthorizationRequest resolve(HttpServletRequest request, String clientRegistrationId) {
        return customizeAuthorizationRequest(request, defaultResolver.resolve(request, clientRegistrationId));
    }

    /**
     * Customizes the authorization request by adding PKCE parameters.
     * 
     * This method enhances the OAuth2 authorization request with PKCE by:
     * 1. Generating a random code verifier using the PkceUtil
     * 2. Storing the code verifier in the HTTP session for later use
     * 3. Generating a code challenge from the code verifier using SHA-256
     * 4. Adding the code_challenge, code_challenge_method, and code_verifier
     *    to the authorization request's additional parameters
     * 
     * The code verifier is stored in the session so that it can be retrieved
     * later when exchanging the authorization code for a token.
     * 
     * @param request The HTTP request, used to access the session
     * @param authorizationRequest The original authorization request from the default resolver
     * @return The customized authorization request with PKCE parameters,
     *         or null if the input authorization request is null
     */
    private OAuth2AuthorizationRequest customizeAuthorizationRequest(
            HttpServletRequest request, OAuth2AuthorizationRequest authorizationRequest) {
        
        if (authorizationRequest == null) {
            return null;
        }

        // Generate and store the code verifier
        String codeVerifier = pkceUtil.generateCodeVerifier();
        HttpSession session = request.getSession(true);
        session.setAttribute(PKCE_CODE_VERIFIER_SESSION_ATTR, codeVerifier);
        
        // Generate the code challenge
        String codeChallenge = pkceUtil.generateCodeChallenge(codeVerifier);
        
        log.debug("Generated PKCE code_verifier (masked) and code_challenge for authorization request");
        
        // Add the PKCE parameters to the authorization request
        Map<String, Object> additionalParameters = new HashMap<>(
                authorizationRequest.getAdditionalParameters());
        additionalParameters.put("code_challenge", codeChallenge);
        additionalParameters.put("code_challenge_method", "S256");
        additionalParameters.put("code_verifier", codeVerifier);
        
        // Build the new authorization request with PKCE parameters
        return OAuth2AuthorizationRequest.from(authorizationRequest)
                .additionalParameters(additionalParameters)
                .build();
    }
}
