# Setup Jenkins Pipeline for Docker Desktop Kubernetes Deployment

## 🎯 Overview
This guide helps you set up a Jenkins pipeline to deploy TestApp to Docker Desktop Kubernetes.

## 📋 Prerequisites
- ✅ Jenkins server running (http://localhost:8081/)
- ✅ Docker Desktop with Kubernetes enabled
- ✅ TestApp source code available
- ✅ Current TestApp deployment running (for testing)

## 🚀 Step-by-Step Jenkins Setup

### 1. Access Jenkins
1. Open http://localhost:8081/ in your browser
2. Complete setup wizard if needed
3. Login with your credentials

### 2. Create New Pipeline Job
1. Click **"New Item"** in Jenkins dashboard
2. Enter name: **"TestApp-DockerDesktop"**
3. Select **"Pipeline"**
4. Click **"OK"**

### 3. Configure Pipeline
Scroll down to **"Pipeline"** section and select:

#### Option A: Pipeline Script (Recommended for testing)
1. Choose **"Pipeline script"**
2. Copy and paste the content from `jenkins/Jenkinsfile-docker-desktop`

#### Option B: Pipeline Script from SCM (Recommended for production)
1. Choose **"Pipeline script from SCM"**
2. **SCM**: Git
3. **Repository URL**: Your Git repository URL
4. **Credentials**: Add your Git credentials if needed
5. **Script Path**: `jenkins/Jenkinsfile-docker-desktop`

### 4. Add Build Parameters (Optional)
1. In job configuration, check **"This project is parameterized"**
2. Add parameters:
   - **String Parameter**: `IMAGE_TAG` (Default: `latest`)
   - **Choice Parameter**: `DEPLOYMENT_ENV` (Choices: `staging`, `production`)
   - **Boolean Parameter**: `SKIP_BUILD` (Default: `false`)

### 5. Save Configuration
Click **"Save"** to save the pipeline configuration.

## 🔧 Pipeline Script Content

Copy this into your Pipeline script:

```groovy
#!/usr/bin/env groovy

pipeline {
    agent any
    
    environment {
        DOCKER_IMAGE = 'home-ai-app'
        IMAGE_TAG = params.IMAGE_TAG ?: 'latest'
        KUBE_NAMESPACE = 'home-ai'
        APP_URL = 'http://localhost:30080'
    }
    
    options {
        timeout(time: 30, unit: 'MINUTES')
        timestamps()
        ansiColor('xterm')
        buildDiscarder(logRotator(numToKeepStr: '5'))
    }
    
    stages {
        stage('Preparation') {
            steps {
                script {
                    echo """
                    ========================================
                    TestApp Docker Desktop Deployment
                    ========================================
                    Docker Image: ${DOCKER_IMAGE}:${IMAGE_TAG}
                    Kubernetes Namespace: ${KUBE_NAMESPACE}
                    Application URL: ${APP_URL}
                    ========================================
                    """
                    
                    cleanWs()
                    checkout scm
                }
            }
        }
        
        stage('Verify Kubernetes') {
            steps {
                script {
                    sh 'kubectl cluster-info'
                    sh 'kubectl get nodes'
                    sh 'kubectl get namespace ${KUBE_NAMESPACE} || echo "Namespace not found"'
                }
            }
        }
        
        stage('Build Docker Image') {
            steps {
                script {
                    echo "Building Docker image: ${DOCKER_IMAGE}:${IMAGE_TAG}"
                    sh "docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} ."
                    sh "docker images | grep ${DOCKER_IMAGE}"
                    echo "Docker image built successfully!"
                }
            }
        }
        
        stage('Deploy Dependencies') {
            steps {
                script {
                    echo "Deploying dependencies to Kubernetes..."
                    
                    sh 'kubectl apply -f k8s/namespace.yml'
                    sh 'kubectl apply -f k8s/postgres-deployment.yml'
                    sh 'kubectl apply -f k8s/redis-deployment.yml'
                    sh 'kubectl apply -f k8s/ollama-deployment-fixed.yml'
                    
                    echo "Waiting for dependencies to be ready..."
                    
                    try {
                        sh 'kubectl wait --for=condition=ready pod -l app=postgres -n ${KUBE_NAMESPACE} --timeout=300s'
                        sh 'kubectl wait --for=condition=ready pod -l app=redis -n ${KUBE_NAMESPACE} --timeout=300s'
                        sh 'kubectl wait --for=condition=ready pod -l app=ollama -n ${KUBE_NAMESPACE} --timeout=300s'
                        echo "✅ All dependencies are ready!"
                    } catch (Exception e) {
                        error "❌ Dependencies failed to become ready: ${e.getMessage()}"
                    }
                }
            }
        }
        
        stage('Deploy Application') {
            steps {
                script {
                    echo "Deploying TestApp to Kubernetes..."
                    
                    sh 'kubectl apply -f k8s/app-deployment.yml'
                    sh 'kubectl apply -f k8s/home-ai-service-external.yml'
                    
                    echo "Application deployed, waiting for it to be ready..."
                    
                    try {
                        sh 'kubectl wait --for=condition=ready pod -l app=home-ai-app -n ${KUBE_NAMESPACE} --timeout=300s'
                        echo "✅ TestApp is ready!"
                    } catch (Exception e) {
                        error "❌ TestApp failed to become ready: ${e.getMessage()}"
                    }
                }
            }
        }
        
        stage('Verify Deployment') {
            steps {
                script {
                    echo "Verifying deployment..."
                    sleep 30
                    
                    sh 'kubectl get pods -n ${KUBE_NAMESPACE}'
                    sh 'kubectl get services -n ${KUBE_NAMESPACE}'
                    
                    try {
                        def healthResponse = sh(
                            script: "curl -s -o /dev/null -w '%{http_code}' ${APP_URL}/health",
                            returnStdout: true
                        ).trim()
                        
                        if (healthResponse == '200') {
                            echo "✅ Health check passed (HTTP ${healthResponse})"
                        } else {
                            error "❌ Health check failed (HTTP ${healthResponse})"
                        }
                    } catch (Exception e) {
                        error "❌ Health check failed: ${e.getMessage()}"
                    }
                }
            }
        }
        
        stage('Display Access Information') {
            steps {
                script {
                    echo """
                    ========================================
                    🎉 DEPLOYMENT SUCCESSFUL! 🎉
                    ========================================
                    
                    🌐 Application URLs:
                    - Main App: ${APP_URL}
                    - Health Check: ${APP_URL}/health
                    - API Health: ${APP_URL}/api/ai/health
                    - Chat UI: ${APP_URL}/chat
                    
                    📊 Kubernetes Commands:
                    - View pods: kubectl get pods -n ${KUBE_NAMESPACE}
                    - View services: kubectl get services -n ${KUBE_NAMESPACE}
                    - View logs: kubectl logs -l app=home-ai-app -n ${KUBE_NAMESPACE}
                    ========================================
                    """
                }
            }
        }
    }
    
    post {
        always {
            cleanWs()
        }
        
        success {
            echo "🎉 TestApp deployed successfully!"
            echo "🌐 Access your application at: ${APP_URL}"
        }
        
        failure {
            echo "❌ Deployment failed!"
            sh 'kubectl get pods -n ${KUBE_NAMESPACE} -o wide || echo "Cannot get pods"'
            sh 'kubectl logs -l app=home-ai-app -n ${KUBE_NAMESPACE} --tail=50 || echo "Cannot get logs"'
            sh 'kubectl get events -n ${KUBE_NAMESPACE} --sort-by=.metadata.creationTimestamp || echo "Cannot get events"'
        }
    }
}
```

## 🚀 Run Your First Pipeline

### 1. Build the Pipeline
1. Go to your Jenkins job: **"TestApp-DockerDesktop"**
2. Click **"Build with Parameters"** (if parameters are configured)
3. Adjust parameters if needed
4. Click **"Build"**

### 2. Monitor the Build
1. Click on the running build to see the console output
2. Watch each stage complete:
   - ✅ Preparation
   - ✅ Verify Kubernetes
   - ✅ Build Docker Image
   - ✅ Deploy Dependencies
   - ✅ Deploy Application
   - ✅ Verify Deployment
   - ✅ Display Access Information

### 3. Verify Deployment
After successful build, access your application:
- **Main App**: http://localhost:30080
- **Health Check**: http://localhost:30080/health
- **Chat UI**: http://localhost:30080/chat

## 🔧 Troubleshooting

### Common Issues

#### 1. "kubectl not found"
```bash
# Make sure kubectl is in PATH
where kubectl
# Add to PATH if needed
```

#### 2. "Docker build failed"
```bash
# Check Docker daemon
docker info
# Check Dockerfile
ls -la Dockerfile
```

#### 3. "Pod not ready"
```bash
# Check pod status
kubectl get pods -n home-ai
kubectl describe pod <pod-name> -n home-ai
kubectl logs <pod-name> -n home-ai
```

#### 4. "Health check failed"
```bash
# Check service
kubectl get services -n home-ai
# Check port forwarding
curl -I http://localhost:30080/health
```

### Debug Commands
```bash
# Check cluster status
kubectl cluster-info
kubectl get nodes

# Check deployment status
kubectl get all -n home-ai

# Check logs
kubectl logs -l app=home-ai-app -n home-ai --tail=100

# Check events
kubectl get events -n home-ai --sort-by=.metadata.creationTimestamp

# Port forward for debugging
kubectl port-forward service/home-ai-service-external 8080:8080 -n home-ai
```

## 🔄 Advanced Configuration

### 1. Add Webhook Triggers
1. In Jenkins job configuration, go to **"Build Triggers"**
2. Check **"GitHub hook trigger for GITScm polling"**
3. Configure webhook in your Git repository

### 2. Add Credentials
1. Go to **Manage Jenkins** → **Manage Credentials**
2. Add credentials for:
   - Git repository access
   - Docker registry (if needed)
   - Kubernetes config (if needed)

### 3. Add Notifications
1. Install Slack plugin in Jenkins
2. Configure Slack webhook
3. Add notification steps in pipeline

### 4. Add Testing Stages
```groovy
stage('Unit Tests') {
    steps {
        sh 'mvn test'
        junit 'target/surefire-reports/**/*.xml'
    }
}

stage('Integration Tests') {
    steps {
        sh 'mvn verify -P integration-tests'
        junit 'target/failsafe-reports/**/*.xml'
    }
}
```

## 📊 Monitoring and Logs

### Jenkins Build History
- View build history in Jenkins dashboard
- Click on builds to see console output
- Check build artifacts and test results

### Kubernetes Monitoring
```bash
# Real-time monitoring
watch kubectl get pods -n home-ai

# Resource usage
kubectl top pods -n home-ai

# Logs streaming
kubectl logs -l app=home-ai-app -n home-ai -f
```

## 🎯 Best Practices

### 1. Pipeline Best Practices
- Use parameters for flexibility
- Add proper error handling
- Include verification stages
- Clean up workspace after builds
- Use proper notifications

### 2. Kubernetes Best Practices
- Use proper resource limits
- Implement health checks
- Use proper labeling
- Monitor pod status
- Implement proper logging

### 3. Security Best Practices
- Don't hardcode credentials
- Use Jenkins credentials store
- Implement proper RBAC
- Use secure images
- Monitor security updates

## 🎉 Success Indicators

✅ **Jenkins Build**: All stages complete successfully
✅ **Kubernetes**: All pods running and ready
✅ **Health Checks**: Application responds to health endpoints
✅ **Access**: Application accessible via browser
✅ **Logs**: No critical errors in logs
✅ **Services**: All services properly configured

## 📱 Quick Access

- **Jenkins**: http://localhost:8081/
- **TestApp**: http://localhost:30080
- **Grafana**: http://localhost:3000 (if deployed)
- **Prometheus**: http://localhost:9090 (if deployed)

## 🚀 Next Steps

1. **Automate builds** with webhooks
2. **Add testing stages** for quality assurance
3. **Implement monitoring** with Prometheus/Grafana
4. **Set up notifications** for build status
5. **Create environments** for staging/production
6. **Add security scanning** to the pipeline

Your Jenkins pipeline for Docker Desktop Kubernetes deployment is now ready! 🎉
