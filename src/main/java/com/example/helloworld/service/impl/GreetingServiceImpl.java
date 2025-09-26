package com.example.helloworld.service.impl;

import com.example.helloworld.model.Greeting;
import com.example.helloworld.service.GreetingService;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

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
