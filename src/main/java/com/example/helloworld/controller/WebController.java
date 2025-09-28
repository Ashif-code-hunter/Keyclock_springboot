package com.example.helloworld.controller;

import lombok.extern.slf4j.Slf4j;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClient;
import org.springframework.security.oauth2.client.OAuth2AuthorizedClientService;
import org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken;
import org.springframework.security.oauth2.core.user.OAuth2User;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

/**
 * Web Controller for serving HTML pages in the application.
 * 
 * This controller handles web page requests and integrates with the OAuth2/JWT
 * authentication system. It provides:
 * 
 * 1. A home page accessible to all users
 * 2. A user page that shows different content based on authentication status
 * 3. An admin page that requires the admin role
 * 
 * For authenticated users, the controller extracts user information from the OAuth2
 * authentication and adds it to the model for rendering in the templates. It also
 * retrieves token information when available to display in the UI.
 * 
 * Unlike the REST controllers, this controller returns view names that are resolved
 * to HTML templates by Spring's view resolver.
 */

@Slf4j
@Controller
public class WebController {

    private final OAuth2AuthorizedClientService authorizedClientService;

    public WebController(OAuth2AuthorizedClientService authorizedClientService) {
        this.authorizedClientService = authorizedClientService;
    }

    @GetMapping("/")
    public String home(@AuthenticationPrincipal OAuth2User principal, Model model) {
        if (principal != null) {
            // Add user information to the model
            model.addAttribute("username", principal.getAttribute("preferred_username"));
            model.addAttribute("name", principal.getAttribute("name"));
            model.addAttribute("email", principal.getAttribute("email"));
            model.addAttribute("authenticated", true);
            
            log.info("User {} accessed home page", (String)principal.getAttribute("preferred_username"));
        } else {
            model.addAttribute("authenticated", false);
            log.info("Anonymous user accessed home page");
        }
        return "index";
    }
    
    @GetMapping("/user-page")
    public String userPage(Model model) {
        // Check if user is authenticated
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        boolean isAuthenticated = authentication != null && authentication.isAuthenticated() && 
                                 !(authentication instanceof AnonymousAuthenticationToken);
        
        log.info("User page accessed. Authentication status: {}", isAuthenticated);
        
        model.addAttribute("authenticated", isAuthenticated);
        
        if (isAuthenticated && authentication instanceof OAuth2AuthenticationToken) {
            OAuth2AuthenticationToken oauthToken = (OAuth2AuthenticationToken) authentication;
            OAuth2User principal = oauthToken.getPrincipal();
            
            // Add user information to the model
            String username = principal.getAttribute("preferred_username");
            model.addAttribute("username", username);
            model.addAttribute("name", principal.getAttribute("name"));
            model.addAttribute("email", principal.getAttribute("email"));
            
            // Get token information if available
            String clientRegistrationId = oauthToken.getAuthorizedClientRegistrationId();
            OAuth2AuthorizedClient client = authorizedClientService.loadAuthorizedClient(
                    clientRegistrationId, oauthToken.getName());
            
            if (client != null && client.getAccessToken() != null) {
                model.addAttribute("tokenType", client.getAccessToken().getTokenType().getValue());
                model.addAttribute("tokenExpiry", client.getAccessToken().getExpiresAt());
                model.addAttribute("hasToken", true);
            } else {
                model.addAttribute("hasToken", false);
            }
            
            log.info("User {} accessed user page", (String)username);
        } else {
            log.info("Anonymous user accessed user page");
            model.addAttribute("hasToken", false);
        }
        
        return "user";
    }
    
    @GetMapping("/admin-page")
    public String adminPage(@AuthenticationPrincipal OAuth2User principal, Model model) {
        // Add user information to the model
        model.addAttribute("username", principal.getAttribute("preferred_username"));
        model.addAttribute("name", principal.getAttribute("name"));
        model.addAttribute("email", principal.getAttribute("email"));
        
        log.info("Admin user {} accessed admin page", (String)principal.getAttribute("preferred_username"));
        return "admin";
    }
}
