package com.example.helloworld;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Main application class for the JWT Authentication Demo.
 * 
 * This class serves as the entry point for the Spring Boot application.
 * The @SpringBootApplication annotation enables auto-configuration,
 * component scanning, and defines this as a configuration class.
 * 
 * The application demonstrates JWT authentication with Keycloak,
 * including OAuth2 login, token validation, and role-based access control.
 */
@SpringBootApplication
public class HelloWorldApplication {

    /**
     * Main method that starts the Spring Boot application.
     * 
     * @param args Command line arguments passed to the application
     */
    public static void main(String[] args) {
        SpringApplication.run(HelloWorldApplication.class, args);
    }
}
