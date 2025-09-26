package com.example.helloworld.controller;

import com.example.helloworld.model.Greeting;
import com.example.helloworld.service.GreetingService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@Slf4j
@RestController
@RequestMapping("/api/v1/greetings")
@RequiredArgsConstructor
public class GreetingController {

    private final GreetingService greetingService;

    /**
     * Regular greeting endpoint that requires authentication.
     * Authentication can be provided via JWT token in Authorization header or via cookie.
     */
    @GetMapping
    public ResponseEntity<Greeting> getGreeting(
            @RequestParam(required = false) String name) {
        
        // Get the current authentication
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        String username = "User";
        
        // Extract username from JWT token if available
        if (authentication instanceof JwtAuthenticationToken) {
            JwtAuthenticationToken jwtToken = (JwtAuthenticationToken) authentication;
            Jwt jwt = jwtToken.getToken();
            username = jwt.getClaimAsString("preferred_username");
            log.info("JWT authenticated user '{}' requested greeting{}", username, (name != null ? " for " + name : ""));
        } else {
            // Get username from other authentication types
            username = authentication.getName();
            log.info("Authenticated user '{}' requested greeting{}", username, (name != null ? " for " + name : ""));
        }
        
        // Generate personalized greeting if name is provided
        if (name != null && !name.isEmpty()) {
            return ResponseEntity.ok(greetingService.getGreeting(name));
        }
        
        // Otherwise, use the username from the authentication
        return ResponseEntity.ok(greetingService.getGreeting(username));
    }
    
    /**
     * Admin-only greeting endpoint that requires the 'admin' role.
     * Authentication can be provided via JWT token in Authorization header or via cookie.
     */
    @GetMapping("/admin")
    @PreAuthorize("hasRole('admin')")
    public ResponseEntity<Greeting> getAdminGreeting() {
        // Get the current authentication
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        String username = "Admin";
        
        // Extract username from JWT token if available
        if (authentication instanceof JwtAuthenticationToken) {
            JwtAuthenticationToken jwtToken = (JwtAuthenticationToken) authentication;
            Jwt jwt = jwtToken.getToken();
            username = jwt.getClaimAsString("preferred_username");
        } else {
            // Get username from other authentication types
            username = authentication.getName();
        }
        
        log.info("Admin user '{}' requested special greeting", username);
        
        return ResponseEntity.ok(Greeting.builder()
                .message("Hello Admin! This is a protected endpoint accessible only to users with the admin role.")
                .timestamp(java.time.LocalDateTime.now().toString())
                .build());
    }
}
