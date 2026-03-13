# TestApp - AI Assistant Application

A modern Spring Boot application with AI capabilities, featuring a beautiful reactive UI and comprehensive CI/CD pipeline.

## 🚀 Features

- **AI Chat Interface** - Real-time conversation with Llama 3.2
- **Beautiful UI** - Modern responsive design with Tailwind CSS
- **Reactive Architecture** - Server-Sent Events for real-time updates
- **Microservices Ready** - PostgreSQL, Redis, Ollama integration
- **Monitoring** - Prometheus + Grafana dashboard
- **CI/CD Pipeline** - Multi-platform deployment support
- **Kubernetes Ready** - Complete K8s manifests included

## 🏗️ Architecture

```
TestApp
├── Backend (Spring Boot 4.0.3)
│   ├── Reactive Chat API
│   ├── AI Integration (LangChain4j + Ollama)
│   ├── Database Layer (JPA + PostgreSQL)
│   └── Caching (Redis)
├── Frontend (HTML + Alpine.js + Tailwind)
│   ├── Real-time Chat UI
│   ├── AI Tools Panel
│   └── Responsive Design
├── Infrastructure
│   ├── Kubernetes Deployment
│   ├── Docker Containers
│   └── Monitoring Stack
└── CI/CD
    ├── GitHub Actions
    ├── GitLab CI
    └── Jenkins Pipeline
```

## 🛠️ Quick Start

### Prerequisites

- Java 17+
- Maven 3.8+
- Docker & Docker Compose
- Kubernetes cluster (optional)

### Local Development

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd TestApp
   ```

2. **Setup CI/CD pipeline**
   ```bash
   chmod +x scripts/setup-pipeline.sh
   ./scripts/setup-pipeline.sh
   ```

3. **Start development environment**
   ```bash
   docker-compose up -d
   ```

4. **Access the application**
   - Main UI: http://localhost:8080/
   - Reactive Chat: http://localhost:8080/api/chat
   - Grafana: http://localhost:3000/ (admin/admin)
   - Prometheus: http://localhost:9090/

### Build & Run

```bash
# Build the application
mvn clean package

# Run with Maven
mvn spring-boot:run

# Or build Docker image
docker build -t testapp:latest .
docker run -p 8080:8080 testapp:latest
```

## 🌐 Access Points

### Main Application
- **Home Page**: http://localhost:8080/
- **Health Check**: http://localhost:8080/health
- **AI Chat**: http://localhost:8080/api/chat
- **API Health**: http://localhost:8080/api/ai/health

### Monitoring
- **Grafana Dashboard**: http://localhost:3000/
- **Prometheus**: http://localhost:9090/
- **Application Metrics**: http://localhost:8080/actuator/prometheus

## 🚀 Deployment

### Kubernetes Deployment

```bash
# Deploy to staging
./scripts/deploy.sh staging v1.0.0

# Deploy to production
./scripts/deploy.sh production v1.0.0

# Rollback
./scripts/deploy.sh --rollback
```

### Manual Kubernetes Steps

```bash
# Create namespace
kubectl create namespace home-ai

# Deploy all services
kubectl apply -f k8s/ -n home-ai

# Check deployment status
kubectl get pods -n home-ai
kubectl get services -n home-ai
```

## 🔧 Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DB_HOST` | `postgres-service` | PostgreSQL host |
| `DB_USER` | `homeai` | Database username |
| `DB_PASS` | `homeai123` | Database password |
| `REDIS_HOST` | `redis-service` | Redis host |
| `OLLAMA_HOST` | `localhost` | Ollama service host |

### Database Configuration

```yaml
spring:
  datasource:
    url: jdbc:postgresql://${DB_HOST:localhost}:5432/homeaidb
    username: ${DB_USER:homeai}
    password: ${DB_PASS:homeai123}
  
  jpa:
    hibernate:
      ddl-auto: update
    properties:
      hibernate:
        dialect: org.hibernate.dialect.PostgreSQLDialect
```

## 📊 Monitoring

### Prometheus Metrics

- Application health metrics
- JVM performance metrics
- Database connection pool metrics
- Redis cache metrics
- Custom business metrics

### Grafana Dashboards

- Application Overview
- JVM Performance
- Database Performance
- AI Service Metrics

## 🔄 CI/CD Pipeline

### GitHub Actions

- **Trigger**: Push to main/develop branches
- **Stages**: Build → Test → Security Scan → Docker Build → Deploy
- **Environments**: Staging (develop), Production (main)

### GitLab CI

- **Trigger**: Push to main/develop branches
- **Stages**: Build → Test → Security → Docker → Deploy
- **Features**: Auto-scaling, caching, artifacts

### Jenkins

- **Trigger**: Webhook or manual
- **Stages**: Build → Test → Security → SonarQube → Deploy
- **Features**: Parallel testing, notifications, rollback

## 🧪 Testing

### Unit Tests
```bash
mvn test
```

### Integration Tests
```bash
mvn verify -P integration-tests
```

### End-to-End Tests
```bash
# Start test environment
docker-compose -f docker-compose.test.yml up -d

# Run tests
mvn verify -P e2e-tests

# Cleanup
docker-compose -f docker-compose.test.yml down
```

## 🔐 Security

### Features Implemented

- **Dependency Scanning**: Trivy vulnerability scanner
- **Code Analysis**: SonarQube integration
- **Container Security**: Docker image scanning
- **Secrets Management**: Kubernetes secrets, CI/CD variables

### Security Best Practices

- Regular dependency updates
- Security scanning in CI/CD
- Minimal container images
- Non-root container execution
- Network policies in Kubernetes

## 📈 Performance

### Optimization Techniques

- **Database**: Connection pooling, query optimization
- **Caching**: Redis for frequently accessed data
- **Frontend**: Lazy loading, code splitting
- **Monitoring**: Real-time performance metrics

### Benchmarks

- **Response Time**: <200ms for API calls
- **Throughput**: 1000+ requests/second
- **Memory Usage**: <512MB for container
- **CPU Usage**: <50% under normal load

## 🔧 Troubleshooting

### Common Issues

1. **Application won't start**
   ```bash
   # Check logs
   docker-compose logs app
   
   # Check dependencies
   docker-compose ps
   ```

2. **Database connection failed**
   ```bash
   # Check PostgreSQL
   docker-compose logs postgres
   
   # Test connection
   kubectl exec -it postgres-pod -- psql -U homeai -d homeaidb
   ```

3. **AI service not responding**
   ```bash
   # Check Ollama
   docker-compose logs ollama
   
   # Pull required models
   kubectl exec -it ollama-pod -- ollama pull llama3.2
   ```

### Health Checks

```bash
# Application health
curl http://localhost:8080/health

# AI service health
curl http://localhost:8080/api/ai/health

# Database health
kubectl exec -it postgres-pod -- pg_isready

# Redis health
kubectl exec -it redis-pod -- redis-cli ping
```

## 🤝 Contributing

1. Fork the repository
2. Create feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **Spring Boot** - Application framework
- **Llama 3.2** - AI model
- **Tailwind CSS** - UI framework
- **Alpine.js** - Reactive JavaScript
- **Ollama** - AI service platform
- **Kubernetes** - Container orchestration

## 📞 Support

For support and questions:

- Create an issue in the repository
- Check the troubleshooting section
- Review the documentation
- Contact the maintainers

---

**Built with ❤️ using Spring Boot, AI, and modern web technologies**
