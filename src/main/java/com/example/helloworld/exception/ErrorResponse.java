package com.example.helloworld.exception;

import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Standard error response model for the application's REST API.
 * 
 * This class provides a consistent error response structure across all API endpoints.
 * It includes:
 * 
 * 1. Timestamp - When the error occurred
 * 2. Status - HTTP status code
 * 3. Error - Error type or description
 * 4. Message - Detailed error message
 * 5. Path - The request path that caused the error
 * 
 * The class uses Lombok annotations to reduce boilerplate code:
 * - @Data - Generates getters, setters, equals, hashCode, and toString methods
 * - @Builder - Implements the Builder pattern for object creation
 * - @NoArgsConstructor - Generates a constructor with no parameters
 * - @AllArgsConstructor - Generates a constructor with all parameters
 */

@Data
@Builder
@NoArgsConstructor
@AllArgsConstructor
public class ErrorResponse {
    private String timestamp;
    private int status;
    private String error;
    private String message;
    private String path;
}
