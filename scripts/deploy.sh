#!/bin/bash

# TestApp Deployment Script
# Usage: ./deploy.sh [environment] [image-tag]

set -e

# Default values
ENVIRONMENT=${1:-staging}
IMAGE_TAG=${2:-latest}
NAMESPACE="home-ai"
APP_NAME="home-ai-app"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl is not installed or not in PATH"
        exit 1
    fi
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "docker is not installed or not in PATH"
        exit 1
    fi
    
    # Check kubernetes connection
    if ! kubectl cluster-info &> /dev/null; then
        log_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Validate environment
validate_environment() {
    case $ENVIRONMENT in
        staging|production)
            ;;
        *)
            log_error "Invalid environment: $ENVIRONMENT. Use 'staging' or 'production'"
            exit 1
            ;;
    esac
    
    log_info "Deploying to $ENVIRONMENT environment"
}

# Build and push Docker image
build_and_push() {
    log_info "Building Docker image with tag: $IMAGE_TAG"
    
    # Build image
    docker build -t $APP_NAME:$IMAGE_TAG .
    
    # Tag for registry (modify as needed)
    REGISTRY="your-registry.com"
    docker tag $APP_NAME:$IMAGE_TAG $REGISTRY/$APP_NAME:$IMAGE_TAG
    docker tag $APP_NAME:$IMAGE_TAG $REGISTRY/$APP_NAME:latest
    
    # Push to registry
    log_info "Pushing Docker image to registry"
    docker push $REGISTRY/$APP_NAME:$IMAGE_TAG
    docker push $REGISTRY/$APP_NAME:latest
    
    log_success "Docker image built and pushed successfully"
}

# Update Kubernetes manifests
update_manifests() {
    log_info "Updating Kubernetes manifests"
    
    # Create backup of original manifests
    mkdir -p k8s/backup
    cp k8s/*.yml k8s/backup/ 2>/dev/null || true
    
    # Update image tag in deployment
    sed -i.bak "s|image: home-ai-app:latest|image: $REGISTRY/$APP_NAME:$IMAGE_TAG|g" k8s/app-deployment.yml
    
    # Update namespace if needed
    if [ "$ENVIRONMENT" != "home-ai" ]; then
        sed -i.bak "s|namespace: home-ai|namespace: $ENVIRONMENT|g" k8s/*.yml
    fi
    
    log_success "Kubernetes manifests updated"
}

# Deploy to Kubernetes
deploy_to_kubernetes() {
    log_info "Deploying to Kubernetes namespace: $NAMESPACE"
    
    # Create namespace if it doesn't exist
    kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -
    
    # Apply all manifests
    kubectl apply -f k8s/ -n $NAMESPACE
    
    # Wait for deployment to be ready
    log_info "Waiting for deployment to be ready..."
    kubectl rollout status deployment/$APP_NAME -n $NAMESPACE --timeout=600s
    
    # Wait for pods to be ready
    kubectl wait --for=condition=ready pod -l app=home-ai-app -n $NAMESPACE --timeout=300s
    
    log_success "Deployment completed successfully"
}

# Run health checks
run_health_checks() {
    log_info "Running health checks..."
    
    # Get service URL
    SERVICE_URL=$(kubectl get service home-ai-service-external -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
    
    if [ -z "$SERVICE_URL" ]; then
        # Try NodePort if LoadBalancer is not available
        NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')
        NODE_PORT=$(kubectl get service home-ai-service-external -n $NAMESPACE -o jsonpath='{.spec.ports[0].nodePort}')
        SERVICE_URL="$NODE_IP:$NODE_PORT"
    fi
    
    if [ -z "$SERVICE_URL" ]; then
        log_warning "Could not determine service URL"
        return 0
    fi
    
    # Test health endpoints
    log_info "Testing health endpoint: http://$SERVICE_URL/health"
    if curl -f -s http://$SERVICE_URL/health > /dev/null; then
        log_success "Health check passed"
    else
        log_error "Health check failed"
        return 1
    fi
    
    # Test AI health endpoint
    log_info "Testing AI health endpoint: http://$SERVICE_URL/api/ai/health"
    if curl -f -s http://$SERVICE_URL/api/ai/health > /dev/null; then
        log_success "AI health check passed"
    else
        log_warning "AI health check failed"
    fi
}

# Rollback function
rollback() {
    log_warning "Rolling back deployment..."
    
    # Restore original manifests
    if [ -d "k8s/backup" ]; then
        cp k8s/backup/*.yml k8s/
        log_info "Original manifests restored"
    fi
    
    # Rollback deployment
    kubectl rollout undo deployment/$APP_NAME -n $NAMESPACE
    
    # Wait for rollback to complete
    kubectl rollout status deployment/$APP_NAME -n $NAMESPACE --timeout=300s
    
    log_success "Rollback completed"
}

# Cleanup function
cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f k8s/*.bak
    log_success "Cleanup completed"
}

# Main deployment flow
main() {
    log_info "Starting deployment of TestApp to $ENVIRONMENT"
    
    # Set trap for cleanup and rollback
    trap cleanup EXIT
    trap 'log_error "Deployment failed, initiating rollback..."; rollback; exit 1' ERR
    
    # Execute deployment steps
    check_prerequisites
    validate_environment
    build_and_push
    update_manifests
    deploy_to_kubernetes
    run_health_checks
    
    log_success "🚀 TestApp deployed successfully to $ENVIRONMENT!"
    
    # Display service information
    echo ""
    log_info "Service Information:"
    kubectl get services -n $NAMESPACE
    echo ""
    log_info "Pod Status:"
    kubectl get pods -n $NAMESPACE
    echo ""
    
    if command -v kubectl &> /dev/null; then
        SERVICE_URL=$(kubectl get service home-ai-service-external -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
        if [ -n "$SERVICE_URL" ]; then
            log_info "Application URL: http://$SERVICE_URL"
        fi
    fi
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [environment] [image-tag]"
        echo "  environment: staging (default) or production"
        echo "  image-tag: Docker image tag (default: latest)"
        echo ""
        echo "Examples:"
        echo "  $0 staging v1.0.0"
        echo "  $0 production"
        echo "  $0"
        exit 0
        ;;
    --rollback)
        rollback
        exit 0
        ;;
    *)
        main
        ;;
esac
