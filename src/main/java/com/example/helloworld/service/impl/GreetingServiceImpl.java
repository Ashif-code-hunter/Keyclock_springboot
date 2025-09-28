package com.example.helloworld.service.impl;

import com.example.helloworld.model.Greeting;
import com.example.helloworld.service.GreetingService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Implementation of the GreetingService interface.
 * 
 * This service provides greeting functionality for the application. It generates
 * personalized greeting messages with timestamps. The service is used by the
 * GreetingController to provide responses for the greeting API endpoints.
 * 
 * The implementation:
 * 1. Creates greeting messages with the current timestamp
 * 2. Provides both default and personalized greetings
 * 3. Uses ISO date-time format for timestamps
 * 
 * This service is a simple example of the service layer in the application's
 * architecture, separating business logic from the controller layer.
 */

@Service
public class GreetingServiceImpl implements GreetingService {

    private static final String DEFAULT_MESSAGE = "Hello, World!";
    private static final DateTimeFormatter FORMATTER = DateTimeFormatter.ISO_LOCAL_DATE_TIME;

    @Override
    public Greeting getGreeting() {
        return Greeting.builder()
                .message(DEFAULT_MESSAGE)
                .timestamp(LocalDateTime.now().format(FORMATTER))
                .build();
    }

    @Override
    public Greeting getGreeting(String name) {
        return Greeting.builder()
                .message("Hello, " + name + "!")
                .timestamp(LocalDateTime.now().format(FORMATTER))
                .build();
    }
}
