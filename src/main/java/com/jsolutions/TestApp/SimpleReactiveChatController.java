package com.jsolutions.TestApp;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;
import reactor.core.publisher.Flux;
import reactor.core.publisher.Sinks;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

@RestController
@RequestMapping("/api/chat")
@CrossOrigin(origins = "*")
public class SimpleReactiveChatController {

    private static final Logger log = LoggerFactory.getLogger(SimpleReactiveChatController.class);
    private final HomeAiService aiService;
    
    // Store active SSE connections
    private final Map<String, SseEmitter> emitters = new ConcurrentHashMap<>();
    private final Map<String, CopyOnWriteArrayList<String>> chatHistories = new ConcurrentHashMap<>();
    
    // Reactive sink for streaming responses
    private final Sinks.Many<ChatMessage> messageSink = Sinks.many().multicast().onBackpressureBuffer();

    public SimpleReactiveChatController(HomeAiService aiService) {
        this.aiService = aiService;
    }

    @PostMapping("/send")
    public ResponseEntity<Map<String, String>> sendMessage(@RequestBody Map<String, String> body) {
        String sessionId = body.getOrDefault("sessionId", UUID.randomUUID().toString());
        String message = body.get("message");
        
        log.info("Chat request - session: {}, message: {}", sessionId, message);
        
        // Add to chat history
        chatHistories.computeIfAbsent(sessionId, k -> new CopyOnWriteArrayList<>())
                    .add("User: " + message);
        
        // Get AI response
        String response = aiService.chat(sessionId, message);
        chatHistories.get(sessionId).add("AI: " + response);
        
        // Broadcast to all connected clients
        ChatMessage chatMessage = new ChatMessage(sessionId, message, response, System.currentTimeMillis());
        messageSink.tryEmitNext(chatMessage);
        
        // Send to specific session's SSE emitter
        SseEmitter emitter = emitters.get(sessionId);
        if (emitter != null) {
            try {
                emitter.send(SseEmitter.event()
                    .name("message")
                    .data(Map.of(
                        "sessionId", sessionId,
                        "userMessage", message,
                        "aiResponse", response,
                        "timestamp", System.currentTimeMillis()
                    )));
            } catch (Exception e) {
                log.error("Error sending SSE message", e);
                emitters.remove(sessionId);
            }
        }
        
        return ResponseEntity.ok(Map.of(
            "response", response,
            "sessionId", sessionId
        ));
    }

    @GetMapping("/stream/{sessionId}")
    public SseEmitter streamChat(@PathVariable String sessionId) {
        SseEmitter emitter = new SseEmitter(30000L); // 30 seconds timeout
        
        emitter.onCompletion(() -> {
            log.info("SSE connection completed for session: {}", sessionId);
            emitters.remove(sessionId);
        });
        
        emitter.onTimeout(() -> {
            log.info("SSE connection timeout for session: {}", sessionId);
            emitters.remove(sessionId);
        });
        
        emitters.put(sessionId, emitter);
        
        // Send chat history if exists
        CopyOnWriteArrayList<String> history = chatHistories.get(sessionId);
        if (history != null) {
            try {
                emitter.send(SseEmitter.event()
                    .name("history")
                    .data(Map.of("messages", history)));
            } catch (Exception e) {
                log.error("Error sending history", e);
            }
        }
        
        // Subscribe to message stream
        messageSink.asFlux()
            .filter(msg -> msg.getSessionId().equals(sessionId))
            .subscribe(
                msg -> {
                    try {
                        emitter.send(SseEmitter.event()
                            .name("message")
                            .data(Map.of(
                                "sessionId", msg.getSessionId(),
                                "userMessage", msg.getUserMessage(),
                                "aiResponse", msg.getAiResponse(),
                                "timestamp", msg.getTimestamp()
                            )));
                    } catch (Exception e) {
                        log.error("Error streaming message", e);
                    }
                },
                error -> log.error("Error in message stream", error),
                () -> log.info("Message stream completed")
            );
        
        return emitter;
    }

    @GetMapping("/history/{sessionId}")
    public ResponseEntity<Map<String, Object>> getChatHistory(@PathVariable String sessionId) {
        CopyOnWriteArrayList<String> history = chatHistories.get(sessionId);
        return ResponseEntity.ok(Map.of(
            "sessionId", sessionId,
            "messages", history != null ? history : new CopyOnWriteArrayList<>()
        ));
    }

    @DeleteMapping("/history/{sessionId}")
    public ResponseEntity<Map<String, String>> clearChatHistory(@PathVariable String sessionId) {
        chatHistories.remove(sessionId);
        return ResponseEntity.ok(Map.of("message", "Chat history cleared"));
    }

    @GetMapping("/active-sessions")
    public ResponseEntity<Map<String, Object>> getActiveSessions() {
        return ResponseEntity.ok(Map.of(
            "activeSessions", emitters.keySet(),
            "totalSessions", emitters.size()
        ));
    }

    // Message record
    public record ChatMessage(String sessionId, String userMessage, String aiResponse, long timestamp) {
        public String getSessionId() { return sessionId; }
        public String getUserMessage() { return userMessage; }
        public String getAiResponse() { return aiResponse; }
        public long getTimestamp() { return timestamp; }
    }
}
