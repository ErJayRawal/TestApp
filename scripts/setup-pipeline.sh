#!/bin/bash

# Pipeline Setup Script for TestApp
# This script helps set up CI/CD pipelines for different platforms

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

# Check if running in Git repository
check_git_repo() {
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        log_error "Not in a Git repository"
        exit 1
    fi
    log_success "Git repository detected"
}

# Setup GitHub Actions
setup_github_actions() {
    log_info "Setting up GitHub Actions..."
    
    # Create .github directory structure
    mkdir -p .github/workflows
    
    # Check if CI/CD file already exists
    if [ -f ".github/workflows/ci-cd.yml" ]; then
        log_warning "GitHub Actions workflow already exists"
        read -p "Do you want to overwrite it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipping GitHub Actions setup"
            return
        fi
    fi
    
    log_success "GitHub Actions workflow is ready"
    log_info "Don't forget to add these secrets to your GitHub repository:"
    echo "  - GITHUB_TOKEN (automatically available)"
    echo "  - KUBE_CONFIG_STAGING"
    echo "  - KUBE_CONFIG_PROD"
    echo "  - SLACK_WEBHOOK (optional)"
}

# Setup GitLab CI
setup_gitlab_ci() {
    log_info "Setting up GitLab CI..."
    
    # Check if .gitlab-ci.yml already exists
    if [ -f ".gitlab-ci.yml" ]; then
        log_warning "GitLab CI configuration already exists"
        read -p "Do you want to overwrite it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipping GitLab CI setup"
            return
        fi
    fi
    
    log_success "GitLab CI configuration is ready"
    log_info "Don't forget to add these CI/CD variables in GitLab:"
    echo "  - CI_REGISTRY_USER"
    echo "  - CI_REGISTRY_PASSWORD"
    echo "  - KUBE_CONTEXT_STAGING"
    echo "  - KUBE_CONTEXT_PROD"
    echo "  - CI_PRIVATE_TOKEN (for cleanup)"
}

# Setup Jenkins
setup_jenkins() {
    log_info "Setting up Jenkins pipeline..."
    
    # Check if Jenkinsfile already exists
    if [ -f "Jenkinsfile" ]; then
        log_warning "Jenkinsfile already exists"
        read -p "Do you want to overwrite it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipping Jenkins setup"
            return
        fi
    fi
    
    log_success "Jenkins pipeline is ready"
    log_info "Make sure you have these Jenkins credentials configured:"
    echo "  - docker-registry-credentials"
    echo "  - kubeconfig-staging"
    echo "  - kubeconfig-prod"
    echo "  - SonarQube token"
    echo "  - Slack webhook"
}

# Setup Docker development environment
setup_docker_dev() {
    log_info "Setting up Docker development environment..."
    
    # Check if docker-compose.yml exists
    if [ -f "docker-compose.yml" ]; then
        log_warning "docker-compose.yml already exists"
        read -p "Do you want to overwrite it? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Skipping Docker Compose setup"
            return
        fi
    fi
    
    log_success "Docker development environment is ready"
    log_info "To start the development environment, run:"
    echo "  docker-compose up -d"
    echo "  docker-compose logs -f app"
}

# Create necessary directories
create_directories() {
    log_info "Creating necessary directories..."
    
    mkdir -p scripts
    mkdir -p k8s/backup
    mkdir -p test
    mkdir -p monitoring/prometheus
    mkdir -p monitoring/grafana/{provisioning,dashboards}
    mkdir -p nginx
    
    log_success "Directories created"
}

# Setup configuration files
setup_configs() {
    log_info "Setting up configuration files..."
    
    # Create prometheus.yml if it doesn't exist
    if [ ! -f "prometheus.yml" ]; then
        cat > prometheus.yml << 'EOF'
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'testapp'
    static_configs:
      - targets: ['app:8080']
    metrics_path: '/actuator/prometheus'
    scrape_interval: 5s

  - job_name: 'postgres'
    static_configs:
      - targets: ['postgres:5432']

  - job_name: 'redis'
    static_configs:
      - targets: ['redis:6379']
EOF
        log_success "prometheus.yml created"
    fi
    
    # Create redis.conf if it doesn't exist
    if [ ! -f "redis.conf" ]; then
        cat > redis.conf << 'EOF'
bind 0.0.0.0
port 6379
save 900 1
save 300 10
save 60 10000
EOF
        log_success "redis.conf created"
    fi
    
    # Create nginx.conf if it doesn't exist
    if [ ! -f "nginx.conf" ]; then
        cat > nginx.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    upstream app {
        server app:8080;
    }

    server {
        listen 80;
        server_name localhost;

        location / {
            proxy_pass http://app;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }
    }
}
EOF
        log_success "nginx.conf created"
    fi
}

# Make scripts executable
make_executable() {
    log_info "Making scripts executable..."
    
    chmod +x scripts/*.sh
    
    log_success "Scripts made executable"
}

# Display next steps
display_next_steps() {
    echo ""
    log_success "🚀 Pipeline setup completed!"
    echo ""
    log_info "Next steps:"
    echo "1. Choose your CI/CD platform:"
    echo "   - GitHub Actions: Push to GitHub and configure repository secrets"
    echo "   - GitLab CI: Push to GitLab and configure CI/CD variables"
    echo "   - Jenkins: Copy Jenkinsfile and configure Jenkins credentials"
    echo ""
    echo "2. For local development:"
    echo "   docker-compose up -d"
    echo "   docker-compose logs -f app"
    echo ""
    echo "3. For deployment:"
    echo "   ./scripts/deploy.sh staging"
    echo "   ./scripts/deploy.sh production"
    echo ""
    echo "4. Access your application:"
    echo "   - Main UI: http://localhost:8080/"
    echo "   - Grafana: http://localhost:3000/ (admin/admin)"
    echo "   - Prometheus: http://localhost:9090/"
    echo ""
}

# Main setup function
main() {
    log_info "Setting up TestApp CI/CD pipeline..."
    
    check_git_repo
    create_directories
    setup_configs
    
    # Ask user which CI/CD platform to setup
    echo ""
    log_info "Which CI/CD platform would you like to set up?"
    echo "1) GitHub Actions"
    echo "2) GitLab CI"
    echo "3) Jenkins"
    echo "4) All of the above"
    echo "5) None (skip CI/CD setup)"
    echo ""
    read -p "Enter your choice (1-5): " -n 1 -r
    echo
    
    case $REPLY in
        1)
            setup_github_actions
            ;;
        2)
            setup_gitlab_ci
            ;;
        3)
            setup_jenkins
            ;;
        4)
            setup_github_actions
            setup_gitlab_ci
            setup_jenkins
            ;;
        5)
            log_info "Skipping CI/CD setup"
            ;;
        *)
            log_error "Invalid choice"
            exit 1
            ;;
    esac
    
    setup_docker_dev
    make_executable
    display_next_steps
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [option]"
        echo ""
        echo "Options:"
        echo "  --help, -h     Show this help message"
        echo "  --github       Setup GitHub Actions only"
        echo "  --gitlab       Setup GitLab CI only"
        echo "  --jenkins      Setup Jenkins only"
        echo "  --docker       Setup Docker environment only"
        echo "  --all          Setup all pipelines"
        echo ""
        exit 0
        ;;
    --github)
        check_git_repo
        create_directories
        setup_configs
        setup_github_actions
        make_executable
        display_next_steps
        ;;
    --gitlab)
        check_git_repo
        create_directories
        setup_configs
        setup_gitlab_ci
        make_executable
        display_next_steps
        ;;
    --jenkins)
        check_git_repo
        create_directories
        setup_configs
        setup_jenkins
        make_executable
        display_next_steps
        ;;
    --docker)
        create_directories
        setup_configs
        setup_docker_dev
        make_executable
        display_next_steps
        ;;
    --all)
        check_git_repo
        create_directories
        setup_configs
        setup_github_actions
        setup_gitlab_ci
        setup_jenkins
        setup_docker_dev
        make_executable
        display_next_steps
        ;;
    *)
        main
        ;;
esac
