function reactiveChat() {
    return {
        // Connection state
        eventSource: null,
        isConnected: false,
        connectionStatusClass: 'disconnected',
        connectionStatusText: 'Disconnected',
        
        // Session data
        sessionId: '',
        messages: [],
        inputMessage: '',
        
        // UI state
        isTyping: false,
        isSending: false,
        showSettings: false,
        soundEnabled: true,
        notificationsEnabled: true,
        theme: 'light',
        
        // Statistics
        totalMessages: 0,
        averageResponseTime: 0,
        responseTimes: [],
        activeUsersCount: 0,
        uptime: 0,
        startTime: Date.now(),
        
        // Typing indicator
        typingTimeout: null,
        
        init() {
            this.sessionId = this.generateSessionId();
            this.connect();
            this.loadStoredMessages();
            this.updateUptime();
            this.checkActiveUsers();
            
            // Cleanup on page unload
            window.addEventListener('beforeunload', () => {
                this.disconnect();
            });
        },
        
        generateSessionId() {
            return 'session_' + Math.random().toString(36).substr(2, 9) + '_' + Date.now();
        },
        
        connect() {
            this.connectionStatusClass = 'connecting';
            this.connectionStatusText = 'Connecting...';
            
            try {
                this.eventSource = new EventSource(`/api/chat/stream/${this.sessionId}`);
                
                this.eventSource.onopen = () => {
                    this.isConnected = true;
                    this.connectionStatusClass = 'connected';
                    this.connectionStatusText = 'Connected';
                    console.log('SSE connection established');
                };
                
                this.eventSource.onmessage = (event) => {
                    try {
                        const data = JSON.parse(event.data);
                        this.handleMessage(data);
                    } catch (error) {
                        console.error('Error parsing SSE message:', error);
                    }
                };
                
                this.eventSource.addEventListener('history', (event) => {
                    try {
                        const data = JSON.parse(event.data);
                        this.loadHistory(data.messages);
                    } catch (error) {
                        console.error('Error loading history:', error);
                    }
                });
                
                this.eventSource.addEventListener('message', (event) => {
                    try {
                        const data = JSON.parse(event.data);
                        this.receiveMessage(data);
                    } catch (error) {
                        console.error('Error receiving message:', error);
                    }
                });
                
                this.eventSource.onerror = (error) => {
                    console.error('SSE connection error:', error);
                    this.handleConnectionError();
                };
                
                this.eventSource.onclose = () => {
                    this.isConnected = false;
                    this.connectionStatusClass = 'disconnected';
                    this.connectionStatusText = 'Disconnected';
                    console.log('SSE connection closed');
                };
                
            } catch (error) {
                console.error('Error creating SSE connection:', error);
                this.handleConnectionError();
            }
        },
        
        disconnect() {
            if (this.eventSource) {
                this.eventSource.close();
                this.eventSource = null;
            }
            this.isConnected = false;
            this.connectionStatusClass = 'disconnected';
            this.connectionStatusText = 'Disconnected';
        },
        
        handleConnectionError() {
            this.isConnected = false;
            this.connectionStatusClass = 'disconnected';
            this.connectionStatusText = 'Connection Error';
            
            // Auto-reconnect after 3 seconds
            setTimeout(() => {
                if (!this.isConnected) {
                    this.connect();
                }
            }, 3000);
        },
        
        async sendMessage() {
            if (!this.inputMessage.trim() || !this.isConnected || this.isSending) return;
            
            const message = this.inputMessage.trim();
            const startTime = Date.now();
            
            // Add user message immediately for better UX
            this.addMessage('user', message);
            this.inputMessage = '';
            this.isSending = true;
            this.isTyping = true;
            
            try {
                const response = await fetch('/api/chat/send', {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                    },
                    body: JSON.stringify({
                        message: message,
                        sessionId: this.sessionId
                    })
                });
                
                if (!response.ok) {
                    throw new Error(`HTTP error! status: ${response.status}`);
                }
                
                const data = await response.json();
                
                // Calculate response time
                const responseTime = Date.now() - startTime;
                this.responseTimes.push(responseTime);
                if (this.responseTimes.length > 10) {
                    this.responseTimes.shift();
                }
                this.averageResponseTime = Math.round(
                    this.responseTimes.reduce((a, b) => a + b, 0) / this.responseTimes.length
                );
                
                // Play sound if enabled
                if (this.soundEnabled) {
                    this.playNotificationSound();
                }
                
                // Show notification if enabled and page is not visible
                if (this.notificationsEnabled && document.hidden) {
                    this.showNotification('New message from AI', data.response);
                }
                
            } catch (error) {
                console.error('Error sending message:', error);
                this.addMessage('error', 'Failed to send message. Please try again.');
            } finally {
                this.isSending = false;
                this.isTyping = false;
            }
        },
        
        receiveMessage(data) {
            this.isTyping = false;
            
            // Add AI response if not already added by SSE
            const lastMessage = this.messages[this.messages.length - 1];
            if (!lastMessage || lastMessage.type !== 'ai' || lastMessage.content !== data.aiResponse) {
                this.addMessage('ai', data.aiResponse);
            }
            
            this.saveMessages();
        },
        
        handleMessage(data) {
            // Handle different types of SSE messages
            if (data.type === 'typing') {
                this.isTyping = data.isTyping;
            } else if (data.type === 'status') {
                this.activeUsersCount = data.activeUsers || 0;
            }
        },
        
        addMessage(type, content) {
            const message = {
                id: Date.now() + '_' + Math.random(),
                type: type,
                content: content,
                timestamp: Date.now()
            };
            
            this.messages.push(message);
            this.totalMessages++;
            
            this.$nextTick(() => {
                this.scrollToBottom();
            });
            
            this.saveMessages();
        },
        
        loadHistory(historyMessages) {
            this.messages = [];
            if (historyMessages && historyMessages.length > 0) {
                historyMessages.forEach((msg, index) => {
                    if (msg.startsWith('User: ')) {
                        this.addMessage('user', msg.substring(6));
                    } else if (msg.startsWith('AI: ')) {
                        this.addMessage('ai', msg.substring(4));
                    }
                });
            }
        },
        
        quickMessage(message) {
            this.inputMessage = message;
            this.sendMessage();
        },
        
        handleTyping() {
            // Clear existing timeout
            if (this.typingTimeout) {
                clearTimeout(this.typingTimeout);
            }
            
            // Set new timeout to stop typing indicator after 1 second
            this.typingTimeout = setTimeout(() => {
                // Could send typing stop event to server
            }, 1000);
        },
        
        clearChat() {
            if (confirm('Are you sure you want to clear the chat history?')) {
                this.messages = [];
                this.saveMessages();
                
                // Clear server-side history
                fetch(`/api/chat/history/${this.sessionId}`, {
                    method: 'DELETE'
                }).catch(error => {
                    console.error('Error clearing server history:', error);
                });
            }
        },
        
        toggleSettings() {
            this.showSettings = !this.showSettings;
        },
        
        toggleEmojiPicker() {
            // Simple emoji picker implementation
            const emojis = ['😀', '😂', '😍', '🤔', '👍', '❤️', '🎉', '🔥', '✨', '💡'];
            const emoji = emojis[Math.floor(Math.random() * emojis.length)];
            this.inputMessage += emoji;
        },
        
        formatTime(timestamp) {
            const date = new Date(timestamp);
            return date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
        },
        
        formatUptime(seconds) {
            const hours = Math.floor(seconds / 3600);
            const minutes = Math.floor((seconds % 3600) / 60);
            const secs = seconds % 60;
            
            if (hours > 0) {
                return `${hours}h ${minutes}m`;
            } else if (minutes > 0) {
                return `${minutes}m ${secs}s`;
            } else {
                return `${secs}s`;
            }
        },
        
        updateUptime() {
            setInterval(() => {
                this.uptime = Math.floor((Date.now() - this.startTime) / 1000);
            }, 1000);
        },
        
        async checkActiveUsers() {
            try {
                const response = await fetch('/api/chat/active-sessions');
                const data = await response.json();
                this.activeUsersCount = data.totalSessions || 0;
            } catch (error) {
                console.error('Error checking active users:', error);
            }
            
            // Check every 30 seconds
            setTimeout(() => this.checkActiveUsers(), 30000);
        },
        
        scrollToBottom() {
            const container = document.getElementById('messagesContainer');
            if (container) {
                container.scrollTop = container.scrollHeight;
            }
        },
        
        saveMessages() {
            const data = {
                messages: this.messages,
                sessionId: this.sessionId
            };
            localStorage.setItem('reactiveChatMessages', JSON.stringify(data));
        },
        
        loadStoredMessages() {
            const stored = localStorage.getItem('reactiveChatMessages');
            if (stored) {
                try {
                    const data = JSON.parse(stored);
                    this.messages = data.messages || [];
                    // Keep current session ID for fresh connection
                } catch (error) {
                    console.error('Error loading stored messages:', error);
                }
            }
        },
        
        playNotificationSound() {
            // Create a simple beep sound
            const audioContext = new (window.AudioContext || window.webkitAudioContext)();
            const oscillator = audioContext.createOscillator();
            const gainNode = audioContext.createGain();
            
            oscillator.connect(gainNode);
            gainNode.connect(audioContext.destination);
            
            oscillator.frequency.value = 800;
            oscillator.type = 'sine';
            
            gainNode.gain.setValueAtTime(0.3, audioContext.currentTime);
            gainNode.gain.exponentialRampToValueAtTime(0.01, audioContext.currentTime + 0.1);
            
            oscillator.start(audioContext.currentTime);
            oscillator.stop(audioContext.currentTime + 0.1);
        },
        
        showNotification(title, body) {
            if ('Notification' in window && Notification.permission === 'granted') {
                new Notification(title, {
                    body: body,
                    icon: '/favicon.ico',
                    tag: 'reactive-chat'
                });
            } else if ('Notification' in window && Notification.permission !== 'denied') {
                Notification.requestPermission().then(permission => {
                    if (permission === 'granted') {
                        new Notification(title, {
                            body: body,
                            icon: '/favicon.ico',
                            tag: 'reactive-chat'
                        });
                    }
                });
            }
        },
        
        // Keyboard shortcuts
        handleKeyboardShortcuts(event) {
            // Ctrl/Cmd + Enter to send message
            if ((event.ctrlKey || event.metaKey) && event.key === 'Enter') {
                event.preventDefault();
                this.sendMessage();
            }
            
            // Escape to clear input
            if (event.key === 'Escape') {
                this.inputMessage = '';
            }
            
            // Ctrl/Cmd + / to toggle settings
            if ((event.ctrlKey || event.metaKey) && event.key === '/') {
                event.preventDefault();
                this.toggleSettings();
            }
        }
    };
}

// Initialize keyboard shortcuts
document.addEventListener('keydown', (event) => {
    const app = Alpine.$data(document.querySelector('[x-data]'));
    if (app && app.handleKeyboardShortcuts) {
        app.handleKeyboardShortcuts(event);
    }
});

// Request notification permission on page load
if ('Notification' in window && Notification.permission === 'default') {
    Notification.requestPermission();
}
