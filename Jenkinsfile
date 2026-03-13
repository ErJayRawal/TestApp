pipeline {
    agent any
    
    environment {
        DOCKER_REGISTRY = 'your-registry.com'
        DOCKER_IMAGE = 'testapp'
        KUBECONFIG_STAGING = credentials('kubeconfig-staging')
        KUBECONFIG_PROD = credentials('kubeconfig-prod')
    }
    
    tools {
        maven 'Maven-3.9.6'
        jdk 'OpenJDK-17'
    }
    
    options {
        buildDiscarder(logRotator(numToKeepStr: '10'))
        timeout(time: 30, unit: 'MINUTES')
        timestamps()
    }
    
    stages {
        
        stage('Checkout') {
            steps {
                checkout scm
            }
        }
        
        stage('Build') {
            steps {
                script {
                    sh 'mvn clean compile'
                }
            }
            post {
                success {
                    archiveArtifacts artifacts: 'target/**', fingerprint: true
                }
            }
        }
        
        stage('Test') {
            parallel {
                stage('Unit Tests') {
                    steps {
                        script {
                            sh 'mvn test'
                        }
                    }
                    post {
                        always {
                            junit 'target/surefire-reports/**/*.xml'
                            publishHTML([
                                allowMissing: false,
                                alwaysLinkToLastBuild: true,
                                keepAll: true,
                                reportDir: 'target/site/surefire-reports',
                                reportFiles: 'index.html',
                                reportName: 'Unit Test Report'
                            ])
                        }
                    }
                }
                
                stage('Integration Tests') {
                    steps {
                        script {
                            // Start test dependencies
                            sh '''
                                docker-compose -f docker-compose.test.yml up -d postgres redis
                                sleep 10
                                mvn verify -P integration-tests
                                docker-compose -f docker-compose.test.yml down
                            '''
                        }
                    }
                }
            }
        }
        
        stage('Security Scan') {
            steps {
                script {
                    // Run Trivy security scan
                    sh '''
                        trivy image --exit-code 0 --severity HIGH,CRITICAL ${DOCKER_REGISTRY}/${DOCKER_IMAGE}:latest || true
                        trivy fs --format json --output trivy-report.json .
                    '''
                    
                    // Archive security report
                    archiveArtifacts artifacts: 'trivy-report.json', fingerprint: true
                }
            }
        }
        
        stage('SonarQube Analysis') {
            steps {
                script {
                    withSonarQubeEnv('SonarQube') {
                        sh 'mvn sonar:sonar'
                    }
                }
            }
        }
        
        stage('Build Docker Image') {
            when {
                anyOf {
                    branch 'main'
                    branch 'develop'
                }
            }
            steps {
                script {
                    def image = docker.build("${DOCKER_REGISTRY}/${DOCKER_IMAGE}:${env.BUILD_NUMBER}")
                    docker.withRegistry("https://${DOCKER_REGISTRY}", 'docker-registry-credentials') {
                        image.push()
                        image.push('latest')
                    }
                }
            }
        }
        
        stage('Deploy to Staging') {
            when {
                branch 'develop'
            }
            steps {
                script {
                    // Update deployment with new image
                    sh """
                        sed -i 's|image: home-ai-app:latest|image: ${DOCKER_REGISTRY}/${DOCKER_IMAGE}:${BUILD_NUMBER}|g' k8s/app-deployment.yml
                    """
                    
                    // Deploy to staging
                    withKubeConfig([credentialsId: 'kubeconfig-staging']) {
                        sh '''
                            kubectl apply -f k8s/ -n staging
                            kubectl rollout status deployment/home-ai-app -n staging --timeout=300s
                        '''
                    }
                }
            }
            post {
                success {
                    script {
                        // Notify staging deployment
                        slackSend(
                            channel: '#deployments',
                            color: 'good',
                            message: "✅ Deployed to staging: ${env.BUILD_NUMBER}"
                        )
                    }
                }
            }
        }
        
        stage('Deploy to Production') {
            when {
                branch 'main'
            }
            input {
                message "Deploy to production?"
                ok "Deploy"
            }
            steps {
                script {
                    // Update deployment with new image
                    sh """
                        sed -i 's|image: home-ai-app:latest|image: ${DOCKER_REGISTRY}/${DOCKER_IMAGE}:${BUILD_NUMBER}|g' k8s/app-deployment.yml
                    """
                    
                    // Deploy to production
                    withKubeConfig([credentialsId: 'kubeconfig-prod']) {
                        sh '''
                            kubectl apply -f k8s/ -n production
                            kubectl rollout status deployment/home-ai-app -n production --timeout=600s
                            kubectl wait --for=condition=ready pod -l app=home-ai-app -n production --timeout=300s
                        '''
                    }
                }
            }
            post {
                success {
                    script {
                        // Run smoke tests
                        sh '''
                            SERVICE_URL=$(kubectl get service home-ai-service-external -n production -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
                            curl -f http://${SERVICE_URL}:30080/health || exit 1
                            curl -f http://${SERVICE_URL}:30080/api/ai/health || exit 1
                        '''
                        
                        // Notify production deployment
                        slackSend(
                            channel: '#deployments',
                            color: 'good',
                            message: "🚀 Deployed to production: ${env.BUILD_NUMBER}"
                        )
                    }
                }
                failure {
                    script {
                        slackSend(
                            channel: '#deployments',
                            color: 'danger',
                            message: "❌ Production deployment failed: ${env.BUILD_NUMBER}"
                        )
                    }
                }
            }
        }
    }
    
    post {
        always {
            // Clean up workspace
            cleanWs()
        }
        success {
            script {
                // Build success notification
                slackSend(
                    channel: '#ci-cd',
                    color: 'good',
                    message: "✅ Build succeeded: ${env.JOB_NAME} - ${env.BUILD_NUMBER}"
                )
            }
        }
        failure {
            script {
                // Build failure notification
                slackSend(
                    channel: '#ci-cd',
                    color: 'danger',
                    message: "❌ Build failed: ${env.JOB_NAME} - ${env.BUILD_NUMBER}"
                )
            }
        }
        unstable {
            script {
                slackSend(
                    channel: '#ci-cd',
                    color: 'warning',
                    message: "⚠️ Build unstable: ${env.JOB_NAME} - ${env.BUILD_NUMBER}"
                )
            }
        }
    }
}

// Custom functions
def withKubeConfig(Closure closure) {
    withCredentials([string(credentialsId: closure.credentialsId, variable: 'KUBE_CONFIG')]) {
        sh 'echo "$KUBE_CONFIG" > kubeconfig'
        sh 'export KUBECONFIG=kubeconfig'
        closure()
        sh 'rm kubeconfig'
    }
}
