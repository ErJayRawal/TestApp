package com.jsolutions.TestApp;

import org.springframework.core.io.ClassPathResource;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.util.FileCopyUtils;
import org.springframework.web.bind.annotation.*;
import java.io.IOException;
import java.nio.charset.StandardCharsets;

@RestController
@RequestMapping("/chat")
public class ChatViewController {

    @GetMapping
    public ResponseEntity<String> chatPage() {
        try {
            Resource resource = new ClassPathResource("static/chat.html");
            byte[] htmlBytes = FileCopyUtils.copyToByteArray(resource.getInputStream());
            String htmlContent = new String(htmlBytes, StandardCharsets.UTF_8);
            
            return ResponseEntity.ok()
                .contentType(MediaType.TEXT_HTML)
                .body(htmlContent);
        } catch (IOException e) {
            return ResponseEntity.notFound().build();
        }
    }
}
