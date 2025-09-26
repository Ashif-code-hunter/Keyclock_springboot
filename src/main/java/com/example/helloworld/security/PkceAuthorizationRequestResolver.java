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
 * Custom OAuth2 authorization request resolver that adds PKCE support.
 * This class extends the default resolver to add code_challenge and code_challenge_method parameters.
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

    @Override
    public OAuth2AuthorizationRequest resolve(HttpServletRequest request) {
        return customizeAuthorizationRequest(request, defaultResolver.resolve(request));
    }

    @Override
    public OAuth2AuthorizationRequest resolve(HttpServletRequest request, String clientRegistrationId) {
        return customizeAuthorizationRequest(request, defaultResolver.resolve(request, clientRegistrationId));
    }

    /**
     * Customizes the authorization request by adding PKCE parameters.
     * @param request the HTTP request
     * @param authorizationRequest the original authorization request
     * @return the customized authorization request with PKCE parameters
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
