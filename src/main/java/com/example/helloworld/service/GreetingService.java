package com.example.helloworld.service;

import com.example.helloworld.model.Greeting;

/**
 * Service interface for greeting operations.
 * 
 * This interface defines the contract for greeting services in the application.
 * It provides methods to generate both default and personalized greeting messages.
 * 
 * Following the interface-based design pattern, this interface allows for:
 * 1. Clear separation of concerns between interface and implementation
 * 2. Easier unit testing through mocking
 * 3. Flexibility to swap implementations without changing client code
 * 4. Adherence to the Dependency Inversion Principle
 * 
 * The implementation of this interface is provided by GreetingServiceImpl.
 */

public interface GreetingService {
    Greeting getGreeting();
    Greeting getGreeting(String name);
}
