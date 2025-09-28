package com.example.helloworld.controller;

import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.HashMap;
import java.util.Map;

/**
 * Health Check Controller for the application.
 * 
 * This controller provides a simple health check endpoint that can be used by:
 * 1. Monitoring systems to verify the application is running
 * 2. Load balancers to determine if the application is healthy
 * 3. Deployment pipelines to verify successful deployment
 * 4. Client applications to check API availability
 * 
 * The endpoint is intentionally public (no authentication required) to allow
 * external systems to check the application status without credentials.
 */

@Slf4j
@RestController
@RequestMapping("/api/v1/health")
public class HealthController {

    @GetMapping
    public ResponseEntity<Map<String, String>> healthCheck() {
        log.info("Health check requested");
        
        Map<String, String> response = new HashMap<>();
        response.put("status", "UP");
        response.put("service", "Hello World Service");
        
        return ResponseEntity.ok(response);
    }
}
