#!/bin/bash

# Jenkins Setup Script for TestApp
# This script sets up Jenkins with all necessary configurations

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
JENKINS_PORT=${JENKINS_PORT:-8081}
JENKINS_ADMIN_PASSWORD=${JENKINS_ADMIN_PASSWORD:-admin123}
DOCKER_REGISTRY=${DOCKER_REGISTRY:-your-registry.com}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        exit 1
    fi
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose is not installed or not in PATH"
        exit 1
    fi
    
    # Check if Docker is running
    if ! docker info &> /dev/null; then
        log_error "Docker is not running"
        exit 1
    fi
    
    log_success "Prerequisites check passed"
}

# Create directories
create_directories() {
    log_info "Creating Jenkins directories..."
    
    mkdir -p jenkins/data
    mkdir -p jenkins/logs
    mkdir -p jenkins/backup
    mkdir -p jenkins/shared-library
    
    log_success "Directories created"
}

# Setup environment variables
setup_environment() {
    log_info "Setting up environment variables..."
    
    cat > jenkins/.env << EOF
# Jenkins Configuration
JENKINS_PORT=${JENKINS_PORT}
JENKINS_ADMIN_PASSWORD=${JENKINS_ADMIN_PASSWORD}

# Registry Configuration
DOCKER_REGISTRY=${DOCKER_REGISTRY}
DOCKER_REGISTRY_USER=${DOCKER_REGISTRY_USER}
DOCKER_REGISTRY_PASSWORD=${DOCKER_REGISTRY_PASSWORD}

# SonarQube Configuration
SONAR_HOST_URL=${SONAR_HOST_URL:-http://localhost:9000}
SONAR_TOKEN=${SONAR_TOKEN}

# Slack Configuration
SLACK_WEBHOOK=${SLACK_WEBHOOK}

# Kubernetes Configuration
KUBE_CONFIG_STAGING=${KUBE_CONFIG_STAGING}
KUBE_CONFIG_PROD=${KUBE_CONFIG_PROD}

# GitHub Configuration
GITHUB_TOKEN=${GITHUB_TOKEN}
GITHUB_USERNAME=${GITHUB_USERNAME}
EOF
    
    log_success "Environment variables configured"
}

# Generate initial admin password
generate_admin_password() {
    log_info "Generating Jenkins admin password..."
    
    if [ -z "$JENKINS_ADMIN_PASSWORD" ]; then
        JENKINS_ADMIN_PASSWORD=$(openssl rand -base64 12)
        log_warning "Generated admin password: $JENKINS_ADMIN_PASSWORD"
    fi
    
    echo "$JENKINS_ADMIN_PASSWORD" > jenkins/admin-password.txt
    chmod 600 jenkins/admin-password.txt
    
    log_success "Admin password saved to jenkins/admin-password.txt"
}

# Create Jenkins jobs configuration
create_jenkins_jobs() {
    log_info "Creating Jenkins job configurations..."
    
    mkdir -p jenkins/jobs
    
    # TestApp CI Job
    cat > jenkins/jobs/testapp-ci.xml << 'EOF'
<?xml version='1.1' encoding='UTF-8'?>
<flow-definition plugin="workflow-job@2.40">
  <actions>
    <org.jenkinsci.plugins.pipeline.modeldefinition.actions.DeclarativeJobAction plugin="pipeline-model-definition@2.2141.v543_p_p0ee1f1"/>
    <org.jenkinsci.plugins.pipeline.modeldefinition.actions.DeclarativeJobAction plugin="pipeline-model-definition@2.2141.v543_p_p0ee1f1" forChild="true"/>
  </actions>
  <description>TestApp CI/CD Pipeline</description>
  <keepDependencies>false</keepDependencies>
  <properties>
    <org.jenkinsci.plugins.workflow.multibranch.BranchJobProperty plugin="workflow-multibranch@2.107">
      <branch plugin="branch-api@2.107">
        <source class="org.jenkinsci.plugins.github.GitHubSCMSource" plugin="github@1.37.1">
          <id>testapp-github</id>
          <credentialsId>github-token</credentialsId>
          <repoOwner>your-org</repoOwner>
          <repository>testapp</repository>
          <traits>
            <org.jenkinsci.plugins.github.GitHubSCMSourceTrait>
              <id>github-scm-trait</id>
            </org.jenkinsci.plugins.github.GitHubSCMSourceTrait>
          </traits>
        </source>
      </branch>
    </org.jenkinsci.plugins.workflow.multibranch.BranchJobProperty>
  </properties>
  <definition class="org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition" plugin="workflow-cps@2659.vf055b_7db_a_281">
    <scm class="hudson.plugins.git.GitSCM" plugin="git@5.2.1">
      <configVersion>2</configVersion>
      <userRemoteConfigs>
        <hudson.plugins.git.UserRemoteConfig>
          <url>https://github.com/your-org/testapp.git</url>
          <credentialsId>github-token</credentialsId>
        </hudson.plugins.git.UserRemoteConfig>
      </userRemoteConfigs>
      <branches>
        <hudson.plugins.git.BranchSpec>
          <name>*/main</name>
        </hudson.plugins.git.BranchSpec>
      </branches>
      <doGenerateSubmoduleConfigurations>false</doGenerateSubmoduleConfigurations>
      <submoduleCfg class="list"/>
      <extensions/>
    </scm>
    <scriptPath>Jenkinsfile-enhanced</scriptPath>
    <lightweight>true</lightweight>
  </definition>
  <triggers/>
  <disabled>false</disabled>
</flow-definition>
EOF

    log_success "Jenkins job configurations created"
}

# Create shared library
create_shared_library() {
    log_info "Creating Jenkins shared library..."
    
    mkdir -p jenkins/shared-library/vars
    
    # Utility functions for shared library
    cat > jenkins/shared-library/vars/buildUtils.groovy << 'EOF'
def buildMavenProject(String goals = 'clean package') {
    sh "mvn ${goals} -Dmaven.repo.local=${env.WORKSPACE}/.m2/repository"
}

def runTests(String testType = 'unit') {
    switch(testType) {
        case 'unit':
            sh 'mvn test'
            junit 'target/surefire-reports/**/*.xml'
            break
        case 'integration':
            sh 'mvn verify -P integration-tests'
            junit 'target/failsafe-reports/**/*.xml'
            break
        case 'performance':
            sh 'k6 run test/performance/smoke-test.js'
            break
        default:
            error "Unknown test type: ${testType}"
    }
}

def buildDockerImage(String imageName, String imageTag) {
    def image = docker.build("${imageName}:${imageTag}")
    return image
}

def pushDockerImage(String imageName, String imageTag, String registry) {
    withDockerRegistry([url: "https://${registry}", credentialsId: 'docker-registry']) {
        docker.image("${registry}/${imageName}:${imageTag}").push()
        docker.image("${registry}/${imageName}:latest").push()
    }
}

def deployToKubernetes(String namespace, String kubeconfigId) {
    withCredentials([file(credentialsId: kubeconfigId, variable: 'KUBECONFIG_PATH')]) {
        sh """
            export KUBECONFIG=$KUBECONFIG_PATH
            kubectl apply -f k8s/ -n ${namespace}
            kubectl rollout status deployment/home-ai-app -n ${namespace} --timeout=600s
        """
    }
}

def runSonarQubeAnalysis() {
    withSonarQubeEnv('SonarQube') {
        sh 'mvn sonar:sonar'
    }
}

def notifySlack(String status, String message) {
    if (env.SLACK_WEBHOOK) {
        def color = status == 'SUCCESS' ? 'good' : status == 'FAILURE' ? 'danger' : 'warning'
        sh """
            curl -X POST -H 'Content-type: application/json' \
            --data '{"channel": "#ci-cd", "color": "${color}", "text": "${message}"}' \
            ${env.SLACK_WEBHOOK}
        """
    }
}

return this
EOF

    # Pipeline utilities
    cat > jenkins/shared-library/vars/pipelineUtils.groovy << 'EOF'
def createDeployment(String environment, String imageTag) {
    def namespace = environment == 'production' ? 'production' : 'staging'
    
    // Update deployment manifests
    sh """
        sed -i.bak 's|image: home-ai-app:latest|image: ${env.DOCKER_REGISTRY}/${env.DOCKER_IMAGE}:${imageTag}|g' k8s/app-deployment.yml
    """
    
    return namespace
}

def runHealthChecks(String namespace) {
    sh """
        sleep 30
        SERVICE_URL=\$(kubectl get service home-ai-service-external -n ${namespace} -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "localhost")
        
        # Test health endpoints
        curl -f -s http://\${SERVICE_URL}:30080/health || exit 1
        curl -f -s http://\${SERVICE_URL}:30080/api/ai/health || exit 1
    """
}

def rollbackDeployment(String namespace) {
    withCredentials([file(credentialsId: "kubeconfig-${namespace}", variable: 'KUBECONFIG_PATH')]) {
        sh """
            export KUBECONFIG=$KUBECONFIG_PATH
            kubectl rollout undo deployment/home-ai-app -n ${namespace}
            kubectl rollout status deployment/home-ai-app -n ${namespace} --timeout=300s
        """
    }
}

def cleanupArtifacts() {
    cleanWs()
    sh 'docker system prune -f || true'
    sh 'rm -f k8s/*.bak || true'
}

return this
EOF

    log_success "Jenkins shared library created"
}

# Setup Docker Compose
setup_docker_compose() {
    log_info "Setting up Docker Compose for Jenkins..."
    
    # Update docker-compose.yml with current settings
    sed -i.bak "s/8081:8080/${JENKINS_PORT}:8080/" jenkins/docker-compose.yml
    
    log_success "Docker Compose configured"
}

# Start Jenkins
start_jenkins() {
    log_info "Starting Jenkins..."
    
    cd jenkins
    docker-compose up -d
    
    log_info "Waiting for Jenkins to start..."
    
    # Wait for Jenkins to be ready
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f -s "http://localhost:${JENKINS_PORT}/login" > /dev/null 2>&1; then
            log_success "Jenkins is ready!"
            break
        fi
        
        log_info "Attempt $attempt/$max_attempts: Jenkins not ready yet..."
        sleep 10
        ((attempt++))
    done
    
    if [ $attempt -gt $max_attempts ]; then
        log_error "Jenkins failed to start within expected time"
        exit 1
    fi
    
    cd ..
}

# Install plugins
install_plugins() {
    log_info "Installing Jenkins plugins..."
    
    # Wait for Jenkins to be fully ready
    sleep 30
    
    # Install plugins using CLI
    cd jenkins
    docker-compose exec -T jenkins /bin/bash -c "
        jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt --plugins txt
        jenkins-cli -s http://localhost:8081/ safe-restart
    "
    
    # Wait for restart
    log_info "Waiting for Jenkins to restart..."
    sleep 60
    
    cd ..
}

# Configure Jenkins
configure_jenkins() {
    log_info "Configuring Jenkins..."
    
    # Create initial admin user
    cd jenkins
    docker-compose exec -T jenkins /bin/bash -c "
        java -jar /opt/jenkins/war/WEB-INF/jenkins-cli.jar -s http://localhost:8081/ \
        create-credentials-by-xml system::system::jenkins _ < /dev/stdin
    " << EOF
<com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl>
  <scope>GLOBAL</scope>
  <id>admin-credentials</id>
  <description>Admin credentials</description>
  <username>admin</username>
  <password>${JENKINS_ADMIN_PASSWORD}</password>
</com.cloudbees.plugins.credentials.impl.UsernamePasswordCredentialsImpl>
EOF
    
    cd ..
}

# Display setup information
display_setup_info() {
    echo ""
    log_success "🚀 Jenkins setup completed!"
    echo ""
    log_info "Jenkins Information:"
    echo "  URL: http://localhost:${JENKINS_PORT}/"
    echo "  Username: admin"
    echo "  Password: $(cat jenkins/admin-password.txt)"
    echo ""
    log_info "Next Steps:"
    echo "1. Access Jenkins at http://localhost:${JENKINS_PORT}/"
    echo "2. Login with admin credentials"
    echo "3. Configure required credentials in Jenkins UI:"
    echo "   - Docker registry credentials"
    echo "   - Kubernetes kubeconfig files"
    echo "   - SonarQube token"
    echo "   - Slack webhook"
    echo "4. Create or import the TestApp pipeline"
    echo "5. Configure webhook triggers from Git repository"
    echo ""
    log_info "Useful Commands:"
    echo "  View logs: cd jenkins && docker-compose logs -f"
    echo "  Stop Jenkins: cd jenkins && docker-compose down"
    echo "  Restart Jenkins: cd jenkins && docker-compose restart"
    echo ""
    log_info "Pipeline Configuration:"
    echo "  - Jenkinsfile: Jenkinsfile-enhanced"
    echo "  - Shared Library: jenkins/shared-library/"
    echo "  - Docker Compose: jenkins/docker-compose.yml"
    echo ""
}

# Cleanup function
cleanup() {
    log_info "Cleaning up temporary files..."
    rm -f jenkins/docker-compose.yml.bak
    log_success "Cleanup completed"
}

# Main setup function
main() {
    log_info "Setting up Jenkins for TestApp..."
    
    # Set trap for cleanup
    trap cleanup EXIT
    
    # Execute setup steps
    check_prerequisites
    create_directories
    setup_environment
    generate_admin_password
    create_jenkins_jobs
    create_shared_library
    setup_docker_compose
    start_jenkins
    install_plugins
    configure_jenkins
    display_setup_info
}

# Handle script arguments
case "${1:-}" in
    --help|-h)
        echo "Usage: $0 [option]"
        echo ""
        echo "Options:"
        echo "  --help, -h     Show this help message"
        echo "  --start        Start Jenkins only"
        echo "  --stop         Stop Jenkins"
        echo "  --restart      Restart Jenkins"
        echo "  --logs         Show Jenkins logs"
        echo "  --cleanup      Remove Jenkins containers and data"
        echo ""
        exit 0
        ;;
    --start)
        cd jenkins && docker-compose up -d
        ;;
    --stop)
        cd jenkins && docker-compose down
        ;;
    --restart)
        cd jenkins && docker-compose restart
        ;;
    --logs)
        cd jenkins && docker-compose logs -f
        ;;
    --cleanup)
        cd jenkins && docker-compose down -v
        sudo rm -rf jenkins/data jenkins/logs
        ;;
    *)
        main
        ;;
esac
