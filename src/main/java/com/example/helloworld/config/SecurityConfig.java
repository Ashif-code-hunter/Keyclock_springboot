package com.example.helloworld.config;

import com.example.helloworld.security.CustomOAuth2TokenClient;
// JwtCookieAuthenticationFilter has been removed
import com.example.helloworld.security.PkceAuthorizationRequestResolver;
import com.example.helloworld.security.PkceUtil;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.convert.converter.Converter;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.client.endpoint.OAuth2AccessTokenResponseClient;
import org.springframework.security.oauth2.client.endpoint.OAuth2AuthorizationCodeGrantRequest;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Security Configuration for the JWT Authentication Demo.
 * 
 * This class configures Spring Security with:
 * 1. OAuth2 login with Keycloak for browser-based authentication
 * 2. JWT token validation for API authentication
 * 3. PKCE (Proof Key for Code Exchange) for enhanced security
 * 4. Role-based access control for protected endpoints
 * 5. CORS configuration for web clients
 * 
 * The configuration defines:
 * - Public endpoints that don't require authentication
 * - Protected endpoints that require authentication
 * - Admin endpoints that require specific roles
 * - JWT token validation and role extraction from Keycloak tokens
 * - OAuth2 login flow with PKCE for web UI
 */

@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {
    
    @Value("${spring.security.oauth2.client.provider.keycloak.issuer-uri}")
    private String issuerUri;

    // PkceUtil is already defined as a @Component, so we don't need to define it as a bean here
    
    @Bean
    public OAuth2AccessTokenResponseClient<OAuth2AuthorizationCodeGrantRequest> accessTokenResponseClient() {
        return new CustomOAuth2TokenClient();
    }
    
    // PkceAuthorizationRequestResolver is already defined as a @Component, so we don't need to define it as a bean here
    
    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http, 
            PkceAuthorizationRequestResolver pkceAuthorizationRequestResolver) throws Exception {
        http
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))
            .csrf(csrf -> csrf.disable())
            .authorizeHttpRequests(authorize -> authorize
                // Public endpoints
                .requestMatchers("/", "/index.html", "/user-page", "/css/**", "/js/**", "/images/**", "/login", "/oauth2/**", "/api/v1/health").permitAll()
                // Client credentials token endpoint
                .requestMatchers("/api/v1/token/client-credentials").permitAll()
                // Token info endpoint
                .requestMatchers("/api/v1/token/info").permitAll()
                // API endpoints that require authentication
                .requestMatchers("/api/v1/greetings").authenticated()
                .requestMatchers("/api/v1/greetings/admin").hasRole("admin")
                // Admin page requires authentication
                .requestMatchers("/admin-page").hasRole("admin")
                .anyRequest().authenticated()
            )
            // Configure JWT as the resource server authentication mechanism
            .oauth2ResourceServer(oauth2 -> oauth2
                .jwt(jwt -> jwt.jwtAuthenticationConverter(jwtAuthenticationConverter()))
            )
            // Configure OAuth2 login for the web UI with our custom token client
            .oauth2Login(oauth2 -> oauth2
                .tokenEndpoint(token -> token
                    .accessTokenResponseClient(accessTokenResponseClient())
                )
                // Enable PKCE for enhanced security
                .authorizationEndpoint(authorization -> authorization
                    .authorizationRequestResolver(pkceAuthorizationRequestResolver)
                )
                .defaultSuccessUrl("/", true)
            )
            // Session management - use stateless for API calls, but allow sessions for web UI
            .sessionManagement(session -> session
                .sessionCreationPolicy(SessionCreationPolicy.ALWAYS)
            )
            // JWT cookie authentication filter has been removed
            ;
            
        return http.build();
    }
    
    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration configuration = new CorsConfiguration();
        configuration.setAllowedOrigins(Arrays.asList("http://localhost:8080"));
        configuration.setAllowedMethods(Arrays.asList("GET", "POST", "PUT", "DELETE", "OPTIONS"));
        configuration.setAllowedHeaders(Arrays.asList("Authorization", "Content-Type", "X-Requested-With"));
        configuration.setAllowCredentials(true);
        
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", configuration);
        return source;
    }
    
    private JwtAuthenticationConverter jwtAuthenticationConverter() {
        JwtAuthenticationConverter jwtAuthenticationConverter = new JwtAuthenticationConverter();
        jwtAuthenticationConverter.setJwtGrantedAuthoritiesConverter(new KeycloakRoleConverter());
        return jwtAuthenticationConverter;
    }
    
    /**
     * Create a JwtDecoder bean that will be used to decode and validate JWT tokens.
     */
    @Bean
    public JwtDecoder jwtDecoder() {
        return NimbusJwtDecoder.withJwkSetUri(issuerUri + "/protocol/openid-connect/certs").build();
    }
    
    static class KeycloakRoleConverter implements Converter<Jwt, Collection<GrantedAuthority>> {
        @Override
        public Collection<GrantedAuthority> convert(Jwt jwt) {
            Map<String, Object> realmAccess = (Map<String, Object>) jwt.getClaims().get("realm_access");
            
            if (realmAccess == null || realmAccess.isEmpty()) {
                return List.of();
            }
            
            @SuppressWarnings("unchecked")
            Collection<String> roles = (Collection<String>) realmAccess.get("roles");
            
            return roles.stream()
                    .map(role -> new SimpleGrantedAuthority("ROLE_" + role))
                    .collect(Collectors.toList());
        }
    }
}
