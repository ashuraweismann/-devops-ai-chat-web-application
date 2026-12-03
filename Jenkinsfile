pipeline {
    agent {
        node {
            label 'rootless-docker'
        }
    }

    environment {
        IMAGE_TAG = "build-${env.BUILD_NUMBER}"
    }

    stages {
        stage('Prepare Environment') {
            steps {
                echo 'Creating server/.env with Jenkins credentials...'
                withCredentials([
                    string(credentialsId: 'JWT_SECRET', variable: 'JWT_SECRET_VAL'),
                    string(credentialsId: 'GROQ_API_KEY', variable: 'GROQ_API_KEY_VAL')
                ]) {
                    sh '''
                        cat << EOF > server/.env
PORT=5000
MONGODB_URI=mongodb://mongodb:27017/devops_ai_chat
JWT_SECRET=${JWT_SECRET_VAL}
JWT_EXPIRES_IN=1d
NODE_ENV=production
GROQ_API_KEY=${GROQ_API_KEY_VAL}
GROQ_MODEL=openai/gpt-oss-20b
EOF
                    '''
                }
            }
        }

        stage('Build & Push Docker Images') {
            steps {
                echo 'Building and pushing images to Docker Hub...'
                withCredentials([usernamePassword(
                    credentialsId: 'DOCKERHUB_CREDENTIALS',
                    usernameVariable: 'DOCKER_USER',
                    passwordVariable: 'DOCKER_PASS'
                )]) {
                    sh '''
                        docker build -t ${DOCKER_USER}/devops-ai-chat-server:${IMAGE_TAG} -t ${DOCKER_USER}/devops-ai-chat-server:latest ./server
                        docker build -t ${DOCKER_USER}/devops-ai-chat-client:${IMAGE_TAG} -t ${DOCKER_USER}/devops-ai-chat-client:latest ./client

                        echo "$DOCKER_PASS" | docker login -u "$DOCKER_USER" --password-stdin
                        docker push ${DOCKER_USER}/devops-ai-chat-server:${IMAGE_TAG}
                        docker push ${DOCKER_USER}/devops-ai-chat-server:latest
                        docker push ${DOCKER_USER}/devops-ai-chat-client:${IMAGE_TAG}
                        docker push ${DOCKER_USER}/devops-ai-chat-client:latest
                        docker logout
                    '''
                }
            }
        }

        stage('Deploy to Azure VM (Ansible)') {
            steps {
                echo 'Deploying application stack to Azure VM via Ansible...'
                withCredentials([
                    sshUserPrivateKey(
                        credentialsId: 'azure-vm-ssh-key',
                        keyFileVariable: 'SSH_KEY_PATH',
                        usernameVariable: 'SSH_USER'
                    ),
                    string(credentialsId: 'JWT_SECRET', variable: 'JWT_SECRET_VAL'),
                    string(credentialsId: 'GROQ_API_KEY', variable: 'GROQ_API_KEY_VAL')
                ]) {
                    sh '''
                        cd ansible
                        ansible-playbook -i inventory.ini playbook.yml \
                            -u "$SSH_USER" \
                            --private-key "$SSH_KEY_PATH" \
                            --extra-vars "jwt_secret=${JWT_SECRET_VAL} groq_api_key=${GROQ_API_KEY_VAL}"
                    '''
                }
            }
        }
    }

    post {
        always {
            sh 'rm -f server/.env'
        }
    }
}
