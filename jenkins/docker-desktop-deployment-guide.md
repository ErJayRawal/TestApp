# Docker Desktop Kubernetes Deployment Guide for TestApp

## 🎯 Overview
This guide helps you deploy TestApp to Docker Desktop Kubernetes using the Jenkins pipeline.

## 📋 Prerequisites
- ✅ Docker Desktop with Kubernetes enabled
- ✅ Jenkins server running (http://localhost:8081/)
- ✅ TestApp source code ready
- ✅ Docker Desktop Kubernetes cluster running

## 🚀 Step-by-Step Deployment

### 1. Verify Kubernetes Cluster
```bash
kubectl cluster-info
kubectl get nodes
```

### 2. Create Namespace
```bash
kubectl apply -f k8s/namespace.yml
```

### 3. Deploy Dependencies
```bash
# Deploy PostgreSQL
kubectl apply -f k8s/postgres-deployment.yml

# Deploy Redis
kubectl apply -f k8s/redis-deployment.yml

# Deploy Ollama (AI Service)
kubectl apply -f k8s/ollama-deployment-fixed.yml

# Wait for all services to be ready
kubectl wait --for=condition=ready pod -l app=postgres -n home-ai --timeout=300s
kubectl wait --for=condition=ready pod -l app=redis -n home-ai --timeout=300s
kubectl wait --for=condition=ready pod -l app=ollama -n home-ai --timeout=300s
```

### 4. Build and Deploy TestApp
```bash
# Build Docker image
docker build -t home-ai-app:latest .

# Deploy TestApp
kubectl apply -f k8s/app-deployment.yml

# Deploy external service
kubectl apply -f k8s/home-ai-service-external.yml

# Wait for deployment
kubectl wait --for=condition=ready pod -l app=home-ai-app -n home-ai --timeout=300s
```

### 5. Verify Deployment
```bash
# Check all pods
kubectl get pods -n home-ai

# Check services
kubectl get services -n home-ai

# Access TestApp
# The app will be available at: http://localhost:30080
```

## 🔧 Jenkins Pipeline Configuration

### 1. Create Jenkins Pipeline Job
1. Open Jenkins: http://localhost:8081/
2. Click "New Item" → "Pipeline"
3. Name: "TestApp-DockerDesktop"
4. Select "Pipeline"
5. Click "OK"

### 2. Configure Pipeline
```groovy
pipeline {
    agent any
    
    environment {
        DOCKER_IMAGE = 'home-ai-app'
        IMAGE_TAG = 'latest'
        KUBE_NAMESPACE = 'home-ai'
    }
    
    stages {
        stage('Checkout') {
            steps {
                git 'https://github.com/your-org/testapp.git'
            }
        }
        
        stage('Build Docker Image') {
            steps {
                script {
                    sh "docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ."
                }
            }
        }
        
        stage('Deploy to Kubernetes') {
            steps {
                script {
                    // Create namespace
                    sh 'kubectl apply -f k8s/namespace.yml'
                    
                    // Deploy dependencies
                    sh 'kubectl apply -f k8s/postgres-deployment.yml'
                    sh 'kubectl apply -f k8s/redis-deployment.yml'
                    sh 'kubectl apply -f k8s/ollama-deployment-fixed.yml'
                    
                    // Wait for dependencies
                    sh 'kubectl wait --for=condition=ready pod -l app=postgres -n home-ai --timeout=300s'
                    sh 'kubectl wait --for=condition=ready pod -l app=redis -n home-ai --timeout=300s'
                    sh 'kubectl wait --for=condition=ready pod -l app=ollama -n home-ai --timeout=300s'
                    
                    // Deploy application
                    sh 'kubectl apply -f k8s/app-deployment.yml'
                    sh 'kubectl apply -f k8s/home-ai-service-external.yml'
                    
                    // Wait for application
                    sh 'kubectl wait --for=condition=ready pod -l app=home-ai-app -n home-ai --timeout=300s'
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                script {
                    // Check pod status
                    sh 'kubectl get pods -n home-ai'
                    
                    // Check services
                    sh 'kubectl get services -n home-ai'
                    
                    // Health check
                    sh 'sleep 30'
                    sh 'curl -f http://localhost:30080/health || exit 1'
                }
            }
        }
    }
    
    post {
        success {
            echo '🎉 TestApp deployed successfully!'
            echo '🌐 Access the app at: http://localhost:30080'
        }
        failure {
            echo '❌ Deployment failed!'
            sh 'kubectl logs -l app=home-ai-app -n home-ai --tail=50'
        }
    }
}
```

### 3. Run Pipeline
1. Click "Build Now" in Jenkins
2. Monitor the build progress
3. Check the deployment status

## 🌐 Access TestApp

After successful deployment:
- **Main App**: http://localhost:30080
- **Health Check**: http://localhost:30080/health
- **API Health**: http://localhost:30080/api/ai/health
- **Chat UI**: http://localhost:30080/chat

## 🔍 Troubleshooting

### Check Pod Status
```bash
kubectl get pods -n home-ai
kubectl describe pod <pod-name> -n home-ai
```

### Check Logs
```bash
kubectl logs -l app=home-ai-app -n home-ai
kubectl logs -l app=postgres -n home-ai
kubectl logs -l app=redis -n home-ai
```

### Port Forwarding (Alternative Access)
```bash
kubectl port-forward service/home-ai-service-external 8080:8080 -n home-ai
```

### Clean Up
```bash
kubectl delete namespace home-ai
docker system prune -f
```

## 📊 Monitoring

### Check Resource Usage
```bash
kubectl top pods -n home-ai
kubectl top nodes
```

### Check Services
```bash
kubectl get services -n home-ai -o wide
kubectl get endpoints -n home-ai
```

## 🔄 Update and Redeploy

### Update Application
```bash
# Build new image
docker build -t home-ai-app:v2.0 .

# Update deployment
kubectl set image deployment/home-ai-app home-ai-app=home-ai-app:v2.0 -n home-ai

# Check rollout status
kubectl rollout status deployment/home-ai-app -n home-ai
```

### Rollback
```bash
kubectl rollout undo deployment/home-ai-app -n home-ai
```

## 🎯 Next Steps

1. **Configure Jenkins Credentials** for Docker registry (if needed)
2. **Set up Webhooks** for automatic builds
3. **Add Monitoring** with Prometheus/Grafana
4. **Configure Ingress** for better URL management
5. **Set up CI/CD** with automated testing

## 📱 Quick Commands

```bash
# Quick deploy
kubectl apply -f k8s/namespace.yml && \
kubectl apply -f k8s/postgres-deployment.yml && \
kubectl apply -f k8s/redis-deployment.yml && \
kubectl apply -f k8s/ollama-deployment-fixed.yml && \
docker build -t home-ai-app:latest . && \
kubectl apply -f k8s/app-deployment.yml && \
kubectl apply -f k8s/home-ai-service-external.yml

# Quick status check
kubectl get all -n home-ai

# Quick access
echo "TestApp URL: http://localhost:30080"
```

## 🎉 Success Indicators

✅ All pods running (`kubectl get pods -n home-ai`)
✅ Services accessible (`kubectl get services -n home-ai`)
✅ Health checks passing (`curl http://localhost:30080/health`)
✅ Jenkins build successful
✅ Application UI loads in browser
