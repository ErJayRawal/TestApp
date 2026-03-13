package com.jsolutions.TestApp;

import dev.langchain4j.service.MemoryId;
import dev.langchain4j.service.SystemMessage;
import dev.langchain4j.service.UserMessage;
import dev.langchain4j.service.spring.AiService;

@AiService
public interface HomeAiService {

    // ── Personal Assistant Chat ──────────────────────────────────────────
    @SystemMessage("""
        You are a helpful personal home AI assistant.
        You help with: answering questions, summarizing documents,
        writing tasks, coding help, and general assistance.
        Be concise, friendly, and helpful.
        Remember the conversation context.
    """)
    String chat(@MemoryId String sessionId,
                @UserMessage String message);

    // ── Smart Summarization ──────────────────────────────────────────────
    @SystemMessage("""
        You are an expert summarizer.
        Create clear, concise summaries preserving key points.
        Format with bullet points for readability.
    """)
    @UserMessage("Summarize this in {{style}} style:\n\n{{text}}")
    String summarize(String text, String style);

    // ── Code Assistant ───────────────────────────────────────────────────
    @SystemMessage("""
        You are a senior Java developer and code assistant.
        Help with writing, reviewing, debugging, and explaining code.
        Always follow best practices and clean code principles.
    """)
    @UserMessage("Task: {{task}}\n\nCode:\n{{code}}")
    String assistWithCode(String task, String code);

    // ── Smart Q&A from documents (RAG) ───────────────────────────────────
    @SystemMessage("""
        Answer questions based ONLY on the provided context.
        If the answer is not in the context, say so clearly.
        Be precise and cite which part of the context you used.
    """)
    @UserMessage("""
        Context from your documents:
        {{context}}
        
        Question: {{question}}
    """)
    String askFromDocuments(String context, String question);
}