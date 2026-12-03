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

        stage('Provision Azure VM (Terraform)') {
            steps {
                echo 'Running Terraform to provision/verify Azure VM...'
                withCredentials([
                    string(credentialsId: 'ARM_CLIENT_ID', variable: 'ARM_CLIENT_ID'),
                    string(credentialsId: 'ARM_CLIENT_SECRET', variable: 'ARM_CLIENT_SECRET'),
                    string(credentialsId: 'ARM_SUBSCRIPTION_ID', variable: 'ARM_SUBSCRIPTION_ID'),
                    string(credentialsId: 'ARM_TENANT_ID', variable: 'ARM_TENANT_ID'),
                    string(credentialsId: 'AZURE_VM_SSH_PUBLIC_KEY', variable: 'TF_VAR_ssh_public_key')
                ]) {
                    dir('terraform') {
                        sh '''
                            terraform init -input=false
                            terraform apply -auto-approve -input=false
                        '''
                        script {
                            env.VM_IP = sh(script: 'terraform output -raw vm_public_ip', returnStdout: true).trim()
                            echo "Azure VM Public IP: ${env.VM_IP}"
                        }
                    }
                }
            }
        }

        stage('Deploy to Azure VM (Ansible)') {
            steps {
                echo "Deploying application stack to Azure VM (${env.VM_IP}) via Ansible..."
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
                        ansible-playbook -i "${env.VM_IP}," playbook.yml \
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
