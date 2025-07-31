pipeline {
    agent {
        kubernetes {
            yaml '''
apiVersion: v1
kind: Pod
spec:
  serviceAccountName: jenkins
  containers:
  - name: kaniko
    image: gcr.io/kaniko-project/executor:debug
    command:
    - /busybox/cat
    tty: true
    volumeMounts:
    - name: docker-config
      mountPath: /kaniko/.docker
  - name: git
    image: alpine/git:latest
    command:
    - cat
    tty: true
  - name: aws-cli
    image: amazon/aws-cli:latest
    command:
    - cat
    tty: true
  volumes:
  - name: docker-config
    configMap:
      name: docker-config
'''
        }
    }
    
    environment {
        ECR_REPO = "${ECR_REPOSITORY_URL}"
        AWS_REGION = "${AWS_DEFAULT_REGION}"
        APP_NAME = "django-app"
        GIT_REPO = "${APPLICATION_GIT_REPO}"
        HELM_REPO = "${HELM_CHARTS_REPO}"
        IMAGE_TAG = "${env.BUILD_NUMBER}-${env.GIT_COMMIT.take(7)}"
    }
    
    stages {
        stage('Checkout Code') {
            steps {
                container('git') {
                    checkout([
                        $class: 'GitSCM',
                        branches: [[name: '*/main']],
                        userRemoteConfigs: [[
                            url: env.GIT_REPO,
                            credentialsId: 'git-credentials'
                        ]]
                    ])
                }
            }
        }
        
        stage('Configure AWS ECR') {
            steps {
                container('aws-cli') {
                    script {
                        // Get ECR login token
                        def ecrLogin = sh(
                            script: "aws ecr get-login-password --region ${AWS_REGION}",
                            returnStdout: true
                        ).trim()
                        
                        // Extract ECR URL
                        def ecrUrl = env.ECR_REPO.split('/')[0]
                        
                        // Create docker config for Kaniko
                        sh """
                            mkdir -p /kaniko/.docker
                            echo '{"auths":{"${ecrUrl}":{"auth":"'"\$(echo -n AWS:${ecrLogin} | base64)"'"}}}' > /kaniko/.docker/config.json
                        """
                    }
                }
            }
        }
        
        stage('Build and Push Image') {
            steps {
                container('kaniko') {
                    script {
                        sh """
                            /kaniko/executor \
                                --context=\${PWD}/lesson-4/django_app \
                                --dockerfile=\${PWD}/lesson-4/django_app/Dockerfile \
                                --destination=${ECR_REPO}:${IMAGE_TAG} \
                                --destination=${ECR_REPO}:latest \
                                --cache=true \
                                --cache-ttl=24h
                        """
                    }
                }
            }
        }
        
        stage('Update Helm Chart') {
            steps {
                container('git') {
                    script {
                        // Clone helm charts repository
                        sh """
                            git config --global user.email "jenkins@example.com"
                            git config --global user.name "Jenkins CI"
                            
                            # Clone the helm charts repo
                            git clone https://\${GIT_USERNAME}:\${GIT_TOKEN}@github.com/\${HELM_REPO} helm-repo
                            cd helm-repo
                            
                            # Update the image tag in values.yaml
                            sed -i "s|tag: .*|tag: ${IMAGE_TAG}|g" charts/django-app/values.yaml
                            
                            # Commit and push changes
                            git add charts/django-app/values.yaml
                            git commit -m "Update Django app image tag to ${IMAGE_TAG}"
                            git push origin main
                        """
                    }
                }
            }
        }
        
        stage('Trigger ArgoCD Sync') {
            steps {
                script {
                    // Optional: Trigger manual sync via ArgoCD API
                    // ArgoCD will auto-sync if configured
                    echo "Image updated to ${IMAGE_TAG}. ArgoCD will sync automatically."
                }
            }
        }
    }
    
    post {
        success {
            echo "Pipeline completed successfully! Image ${IMAGE_TAG} deployed."
        }
        failure {
            echo "Pipeline failed. Please check the logs."
        }
        always {
            cleanWs()
        }
    }
}