#!/bin/bash

# Docker Desktop Kubernetes Deployment Script for TestApp

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Configuration
DOCKER_IMAGE="home-ai-app"
IMAGE_TAG="latest"
NAMESPACE="home-ai"
APP_URL="http://localhost:30080"

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed or not in PATH"
        exit 1
    fi
    
    # Check Docker Desktop Kubernetes
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Docker Desktop Kubernetes is not running"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Build Docker image
build_image() {
    log_info "Building Docker image: ${DOCKER_IMAGE}:${IMAGE_TAG}"
    
    if docker build -t ${DOCKER_IMAGE}:${IMAGE_TAG} .; then
        log_success "Docker image built successfully"
    else
        log_error "Failed to build Docker image"
        exit 1
    fi
}

# Deploy to Kubernetes
deploy_kubernetes() {
    log_info "Deploying to Kubernetes..."
    
    # Create namespace
    log_info "Creating namespace: ${NAMESPACE}"
    kubectl apply -f k8s/namespace.yml
    
    # Deploy dependencies
    log_info "Deploying PostgreSQL..."
    kubectl apply -f k8s/postgres-deployment.yml
    
    log_info "Deploying Redis..."
    kubectl apply -f k8s/redis-deployment.yml
    
    log_info "Deploying Ollama..."
    kubectl apply -f k8s/ollama-deployment-fixed.yml
    
    # Wait for dependencies
    log_info "Waiting for dependencies to be ready..."
    kubectl wait --for=condition=ready pod -l app=postgres -n ${NAMESPACE} --timeout=300s
    kubectl wait --for=condition=ready pod -l app=redis -n ${NAMESPACE} --timeout=300s
    kubectl wait --for=condition=ready pod -l app=ollama -n ${NAMESPACE} --timeout=300s
    
    log_success "All dependencies are ready"
    
    # Deploy application
    log_info "Deploying TestApp..."
    kubectl apply -f k8s/app-deployment.yml
    kubectl apply -f k8s/home-ai-service-external.yml
    
    # Wait for application
    log_info "Waiting for TestApp to be ready..."
    kubectl wait --for=condition=ready pod -l app=home-ai-app -n ${NAMESPACE} --timeout=300s
    
    log_success "TestApp deployed successfully"
}

# Verify deployment
verify_deployment() {
    log_info "Verifying deployment..."
    
    # Wait a bit for services to start
    sleep 30
    
    # Check pods
    log_info "Checking pod status..."
    kubectl get pods -n ${NAMESPACE}
    
    # Check services
    log_info "Checking services..."
    kubectl get services -n ${NAMESPACE}
    
    # Health check
    log_info "Performing health check..."
    if curl -f -s ${APP_URL}/health > /dev/null; then
        log_success "Health check passed"
    else
        log_error "Health check failed"
        return 1
    fi
    
    # API health check
    log_info "Checking API health..."
    if curl -f -s ${APP_URL}/api/ai/health > /dev/null; then
        log_success "API health check passed"
    else
        log_warning "API health check failed (may still be starting)"
    fi
}

# Display access information
display_info() {
    echo ""
    log_success "🎉 DEPLOYMENT SUCCESSFUL! 🎉"
    echo ""
    echo "🌐 Application URLs:"
    echo "  - Main App: ${APP_URL}"
    echo "  - Health Check: ${APP_URL}/health"
    echo "  - API Health: ${APP_URL}/api/ai/health"
    echo "  - Chat UI: ${APP_URL}/chat"
    echo ""
    echo "📊 Kubernetes Commands:"
    echo "  - View pods: kubectl get pods -n ${NAMESPACE}"
    echo "  - View services: kubectl get services -n ${NAMESPACE}"
    echo "  - View logs: kubectl logs -l app=home-ai-app -n ${NAMESPACE}"
    echo ""
    echo "🔄 Update Commands:"
    echo "  - Redeploy: kubectl apply -f k8s/app-deployment.yml"
    echo "  - Rollback: kubectl rollout undo deployment/home-ai-app -n ${NAMESPACE}"
    echo ""
    echo "🧹 Cleanup:"
    echo "  - Delete all: kubectl delete namespace ${NAMESPACE}"
    echo ""
}

# Cleanup function
cleanup() {
    if [ $? -ne 0 ]; then
        log_error "Deployment failed!"
        echo ""
        log_info "Pod status:"
        kubectl get pods -n ${NAMESPACE} -o wide || echo "Cannot get pods"
        echo ""
        log_info "Recent logs:"
        kubectl logs -l app=home-ai-app -n ${NAMESPACE} --tail=50 || echo "Cannot get logs"
        echo ""
        log_info "Events:"
        kubectl get events -n ${NAMESPACE} --sort-by=.metadata.creationTimestamp || echo "Cannot get events"
    fi
}

# Main function
main() {
    log_info "Starting TestApp deployment to Docker Desktop Kubernetes..."
    
    # Set trap for cleanup
    trap cleanup EXIT
    
    # Execute deployment steps
    check_prerequisites
    build_image
    deploy_kubernetes
    verify_deployment
    display_info
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [option]"
        echo ""
        echo "Options:"
        echo "  --help, -h     Show this help message"
        echo "  --clean        Clean up deployment"
        echo "  --status       Show deployment status"
        echo "  --logs         Show application logs"
        echo "  --build-only   Build Docker image only"
        echo ""
        exit 0
        ;;
    --clean)
        log_info "Cleaning up deployment..."
        kubectl delete namespace ${NAMESPACE} --ignore-not-found=true
        log_success "Cleanup completed"
        exit 0
        ;;
    --status)
        log_info "Deployment status:"
        kubectl get all -n ${NAMESPACE}
        exit 0
        ;;
    --logs)
        log_info "Application logs:"
        kubectl logs -l app=home-ai-app -n ${NAMESPACE} -f
        exit 0
        ;;
    --build-only)
        check_prerequisites
        build_image
        log_success "Docker image built successfully"
        exit 0
        ;;
    *)
        main
        ;;
esac
