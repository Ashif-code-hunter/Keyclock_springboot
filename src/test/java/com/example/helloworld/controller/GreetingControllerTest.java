package com.example.helloworld.controller;

import com.example.helloworld.model.Greeting;
import com.example.helloworld.service.GreetingService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(GreetingController.class)
public class GreetingControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockBean
    private GreetingService greetingService;

    @Test
    public void testGetGreetingWithoutName() throws Exception {
        Greeting greeting = new Greeting("Hello, World!", "2025-09-25T16:00:00");
        
        when(greetingService.getGreeting()).thenReturn(greeting);
        
        mockMvc.perform(get("/api/v1/greetings")
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.message").value("Hello, World!"))
                .andExpect(jsonPath("$.timestamp").value("2025-09-25T16:00:00"));
    }
    
    @Test
    public void testGetGreetingWithName() throws Exception {
        Greeting greeting = new Greeting("Hello, John!", "2025-09-25T16:00:00");
        
        when(greetingService.getGreeting(anyString())).thenReturn(greeting);
        
        mockMvc.perform(get("/api/v1/greetings?name=John")
                .contentType(MediaType.APPLICATION_JSON))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.message").value("Hello, John!"))
                .andExpect(jsonPath("$.timestamp").value("2025-09-25T16:00:00"));
    }
}
