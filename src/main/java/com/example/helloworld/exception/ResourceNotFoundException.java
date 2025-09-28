package com.example.helloworld.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ResponseStatus;

/**
 * Exception thrown when a requested resource cannot be found.
 * 
 * This exception is used when a client requests a resource (such as a user, record,
 * or entity) that doesn't exist in the system. The @ResponseStatus annotation
 * automatically maps this exception to HTTP 404 Not Found responses when thrown
 * from controller methods.
 * 
 * This exception is typically thrown in service layers when looking up entities
 * by ID or other unique identifiers, and the lookup fails to find a matching record.
 * 
 * The GlobalExceptionHandler provides additional handling for this exception to
 * ensure consistent error response formatting.
 */

@ResponseStatus(HttpStatus.NOT_FOUND)
public class ResourceNotFoundException extends RuntimeException {
    
    public ResourceNotFoundException(String message) {
        super(message);
    }
    
    public ResourceNotFoundException(String message, Throwable cause) {
        super(message, cause);
    }
}
