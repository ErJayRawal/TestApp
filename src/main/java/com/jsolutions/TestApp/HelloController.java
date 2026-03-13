package com.jsolutions.TestApp;

import org.springframework.stereotype.Controller;
import org.springframework.web.bind.annotation.*;
import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonProperty;
import java.util.List;
import java.util.Map;

@Controller
public class HelloController {

    @GetMapping("/")
    public String index() {
        return "forward:/index.html";
    }

    @GetMapping("/health")
    @ResponseBody
    public String health() {
        return "UP";
    }

    // Record deserialization example - no ObjectMapper needed
    @PostMapping("/user")
    @ResponseBody
    public String createUser(@RequestBody UserRecord user) {
        return "Created user: " + user.name() + ", Age: " + user.age();
    }

    @GetMapping("/user")
    @ResponseBody
    public UserRecord getUser() {
        return new UserRecord("John Doe", 30, "john@example.com");
    }

    // Java 16+ Record with built-in JSON support
    public record UserRecord(
        String name,
        int age,
        String email
    ) {
        // Custom constructor for validation
        public UserRecord {
            if (age < 0) {
                throw new IllegalArgumentException("Age cannot be negative");
            }
            if (email == null || !email.contains("@")) {
                throw new IllegalArgumentException("Invalid email");
            }
        }
    }

    // Alternative: Manual JSON parsing without ObjectMapper
    @PostMapping("/user-manual")
    @ResponseBody
    public String createUserManual(@RequestBody String jsonBody) {
        // Simple manual parsing (for demonstration)
        Map<String, Object> data = parseJsonSimple(jsonBody);
        String name = (String) data.get("name");
        int age = ((Number) data.get("age")).intValue();
        String email = (String) data.get("email");
        
        UserRecord user = new UserRecord(name, age, email);
        return "Created user manually: " + user.name();
    }

    // Very basic JSON parser (for demonstration - use a proper library in production)
    private Map<String, Object> parseJsonSimple(String json) {
        Map<String, Object> result = new java.util.HashMap<>();
        
        // Remove braces and split by comma
        String content = json.replaceAll("[{}]", "").trim();
        String[] pairs = content.split(",");
        
        for (String pair : pairs) {
            String[] keyValue = pair.split(":", 2);
            if (keyValue.length == 2) {
                String key = keyValue[0].trim().replaceAll("\"", "");
                String value = keyValue[1].trim().replaceAll("\"", "");
                
                // Try to parse as number
                try {
                    result.put(key, Integer.parseInt(value));
                } catch (NumberFormatException e) {
                    result.put(key, value);
                }
            }
        }
        
        return result;
    }
}
