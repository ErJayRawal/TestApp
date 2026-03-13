function chatApp() {
    return {
        messages: [],
        inputMessage: '',
        isTyping: false,
        status: 'Connected',
        sessionId: '',
        
        // Summarize tool
        summarizeText: '',
        summarizeStyle: 'brief',
        summary: '',
        
        // Code assistant tool
        codeTask: 'review',
        codeText: '',
        codeResult: '',
        
        isProcessing: false,
        
        init() {
            this.sessionId = this.generateSessionId();
            this.checkStatus();
            this.loadStoredMessages();
        },
        
        generateSessionId() {
            return 'session_' + Math.random().toString(36).substr(2, 9);
        },
        
        async checkStatus() {
            try {
                const response = await fetch('/api/ai/health');
                const data = await response.json();
                this.status = data.status === 'UP' ? 'Connected' : 'Disconnected';
            } catch (error) {
                this.status = 'Disconnected';
            }
        },
        
        async sendMessage() {
            if (!this.inputMessage.trim() || this.isTyping) return;
            
            const userMessage = {
                id: Date.now(),
                sender: 'user',
                text: this.inputMessage,
                timestamp: this.getCurrentTime()
            };
            
            this.messages.push(userMessage);
            const messageText = this.inputMessage;
            this.inputMessage = '';
            this.isTyping = true;
            this.saveMessages();
            
            try {
                const response = await fetch('/api/ai/chat', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                    },
                    body: JSON.stringify({
                        message: messageText,
                        sessionId: this.sessionId
                    })
                });
                
                const data = await response.json();
                
                const aiMessage = {
                    id: Date.now() + 1,
                    sender: 'ai',
                    text: data.response,
                    timestamp: this.getCurrentTime()
                };
                
                this.messages.push(aiMessage);
                this.saveMessages();
                
            } catch (error) {
                console.error('Error sending message:', error);
                const errorMessage = {
                    id: Date.now() + 1,
                    sender: 'ai',
                    text: 'Sorry, I encountered an error. Please try again.',
                    timestamp: this.getCurrentTime()
                };
                this.messages.push(errorMessage);
            } finally {
                this.isTyping = false;
                this.scrollToBottom();
            }
        },
        
        async summarize() {
            if (!this.summarizeText.trim() || this.isProcessing) return;
            
            this.isProcessing = true;
            this.summary = '';
            
            try {
                const response = await fetch('/api/ai/summarize', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                    },
                    body: JSON.stringify({
                        text: this.summarizeText,
                        style: this.summarizeStyle
                    })
                });
                
                const data = await response.json();
                this.summary = data.summary;
                
            } catch (error) {
                console.error('Error summarizing:', error);
                this.summary = 'Error: Could not summarize text. Please try again.';
            } finally {
                this.isProcessing = false;
            }
        },
        
        async assistCode() {
            if (!this.codeText.trim() || this.isProcessing) return;
            
            this.isProcessing = true;
            this.codeResult = '';
            
            try {
                const response = await fetch('/api/ai/code', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                    },
                    body: JSON.stringify({
                        task: this.codeTask,
                        code: this.codeText
                    })
                });
                
                const data = await response.json();
                this.codeResult = data.result;
                
            } catch (error) {
                console.error('Error assisting with code:', error);
                this.codeResult = 'Error: Could not process code. Please try again.';
            } finally {
                this.isProcessing = false;
            }
        },
        
        quickAction(action) {
            const actions = {
                hello: 'Hello! Can you introduce yourself and tell me what you can help me with?',
                help: 'What are your main capabilities and how can I make the best use of your features?',
                joke: 'Can you tell me a programming joke or a fun tech-related story?'
            };
            
            this.inputMessage = actions[action] || '';
            this.sendMessage();
        },
        
        clearChat() {
            if (confirm('Are you sure you want to clear the chat history?')) {
                this.messages = [];
                this.sessionId = this.generateSessionId();
                localStorage.removeItem('chatMessages');
                localStorage.removeItem('sessionId');
            }
        },
        
        getCurrentTime() {
            const now = new Date();
            return now.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
        },
        
        scrollToBottom() {
            setTimeout(() => {
                const chatMessages = document.getElementById('chatMessages');
                chatMessages.scrollTop = chatMessages.scrollHeight;
            }, 100);
        },
        
        saveMessages() {
            const data = {
                messages: this.messages,
                sessionId: this.sessionId
            };
            localStorage.setItem('chatMessages', JSON.stringify(data));
        },
        
        loadStoredMessages() {
            const stored = localStorage.getItem('chatMessages');
            if (stored) {
                try {
                    const data = JSON.parse(stored);
                    this.messages = data.messages || [];
                    this.sessionId = data.sessionId || this.generateSessionId();
                } catch (error) {
                    console.error('Error loading stored messages:', error);
                }
            }
        }
    };
}

// Auto-scroll to bottom when new messages are added
const observer = new MutationObserver(() => {
    const chatMessages = document.getElementById('chatMessages');
    if (chatMessages) {
        chatMessages.scrollTop = chatMessages.scrollHeight;
    }
});

// Start observing when DOM is ready
document.addEventListener('DOMContentLoaded', () => {
    const chatMessages = document.getElementById('chatMessages');
    if (chatMessages) {
        observer.observe(chatMessages, { childList: true });
    }
});

// Keyboard shortcuts
document.addEventListener('keydown', (e) => {
    // Ctrl/Cmd + K to focus chat input
    if ((e.ctrlKey || e.metaKey) && e.key === 'k') {
        e.preventDefault();
        document.querySelector('input[x-model="inputMessage"]').focus();
    }
    
    // Escape to clear input
    if (e.key === 'Escape') {
        const app = Alpine.store('chatApp') || window.chatApp;
        if (app) {
            app.inputMessage = '';
        }
    }
});

// Add some nice animations
document.addEventListener('alpine:initialized', () => {
    // Add fade-in animation to cards
    const cards = document.querySelectorAll('.bg-white');
    cards.forEach((card, index) => {
        card.style.opacity = '0';
        card.style.transform = 'translateY(20px)';
        setTimeout(() => {
            card.style.transition = 'all 0.5s ease-out';
            card.style.opacity = '1';
            card.style.transform = 'translateY(0)';
        }, index * 100);
    });
});
