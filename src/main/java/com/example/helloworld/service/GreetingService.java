package com.example.helloworld.service;

import com.example.helloworld.model.Greeting;

public interface GreetingService {
    Greeting getGreeting();
    Greeting getGreeting(String name);
}
