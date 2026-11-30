pipeline {
    agent {
        node {
            label 'test-agent'
        }
    }

    environment {
        IMAGE_TAG = "build-${env.BUILD_NUMBER}"
    }

    stages {
        stage('Prepare Environment') {
            steps {
                echo 'Fetching app secrets from Vault and creating server/.env...'
                script {
                    def secrets = [
                        [path: 'secret/devops-ai-chat/dev', engineVersion: 2, secretValues: [
                            [envVar: 'JWT_SECRET_VAL', vaultKey: 'JWT_SECRET'],
                            [envVar: 'GROQ_API_KEY_VAL', vaultKey: 'GROQ_API_KEY']
                        ]]
                    ]
                    def configuration = [
                        vaultUrl: 'http://host.docker.internal:8200',
                        vaultCredentialId: 'vault-devops-ai-chat-approle'
                    ]
                    withVault([configuration: configuration, vaultSecrets: secrets]) {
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
        }

        stage('Build & Push Docker Images') {
            steps {
                echo 'Building and pushing client & server images to Docker Hub...'
                script {
                    def secrets = [
                        [path: 'secret/devops-ai-chat/dev', engineVersion: 2, secretValues: [
                            [envVar: 'DOCKERHUB_USER', vaultKey: 'DOCKERHUB_USER'],
                            [envVar: 'DOCKERHUB_TOKEN', vaultKey: 'DOCKERHUB_TOKEN']
                        ]]
                    ]
                    def configuration = [
                        vaultUrl: 'http://host.docker.internal:8200',
                        vaultCredentialId: 'vault-devops-ai-chat-approle'
                    ]
                    withVault([configuration: configuration, vaultSecrets: secrets]) {
                        sh '''
                            docker build -t ${DOCKERHUB_USER}/devops-ai-chat-server:${IMAGE_TAG} -t ${DOCKERHUB_USER}/devops-ai-chat-server:latest ./server
                            docker build -t ${DOCKERHUB_USER}/devops-ai-chat-client:${IMAGE_TAG} -t ${DOCKERHUB_USER}/devops-ai-chat-client:latest ./client

                            echo "$DOCKERHUB_TOKEN" | docker login -u "$DOCKERHUB_USER" --password-stdin
                            docker push ${DOCKERHUB_USER}/devops-ai-chat-server:${IMAGE_TAG}
                            docker push ${DOCKERHUB_USER}/devops-ai-chat-server:latest
                            docker push ${DOCKERHUB_USER}/devops-ai-chat-client:${IMAGE_TAG}
                            docker push ${DOCKERHUB_USER}/devops-ai-chat-client:latest
                            docker logout
                        '''
                    }
                }
            }
        }

        stage('Provision Azure VM (Terraform)') {
            steps {
                echo 'Running Terraform to provision/verify Azure VM...'
                script {
                    def secrets = [
                        [path: 'secret/devops-ai-chat/dev', engineVersion: 2, secretValues: [
                            [envVar: 'ARM_CLIENT_ID', vaultKey: 'ARM_CLIENT_ID'],
                            [envVar: 'ARM_CLIENT_SECRET', vaultKey: 'ARM_CLIENT_SECRET'],
                            [envVar: 'ARM_SUBSCRIPTION_ID', vaultKey: 'ARM_SUBSCRIPTION_ID'],
                            [envVar: 'ARM_TENANT_ID', vaultKey: 'ARM_TENANT_ID'],
                            [envVar: 'TF_VAR_ssh_public_key', vaultKey: 'VM_SSH_PUBLIC_KEY']
                        ]]
                    ]
                    def configuration = [
                        vaultUrl: 'http://host.docker.internal:8200',
                        vaultCredentialId: 'vault-devops-ai-chat-approle'
                    ]
                    withVault([configuration: configuration, vaultSecrets: secrets]) {
                        dir('terraform') {
                            sh '''
                                terraform init -input=false
                                terraform apply -auto-approve -input=false
                            '''
                            env.VM_IP = sh(script: 'terraform output -raw vm_public_ip', returnStdout: true).trim()
                            echo "Azure VM Public IP: ${env.VM_IP}"
                        }
                    }
                }
            }
        }

        stage('Deploy to Azure VM (Ansible)') {
            steps {
                echo "Deploying stack to Azure VM (${env.VM_IP})..."
                script {
                    def secrets = [
                        [path: 'secret/devops-ai-chat/dev', engineVersion: 2, secretValues: [
                            [envVar: 'DOCKERHUB_USER', vaultKey: 'DOCKERHUB_USER'],
                            [envVar: 'VM_SSH_PRIVATE_KEY_B64', vaultKey: 'VM_SSH_PRIVATE_KEY_B64']
                        ]]
                    ]
                    def configuration = [
                        vaultUrl: 'http://host.docker.internal:8200',
                        vaultCredentialId: 'vault-devops-ai-chat-approle'
                    ]
                    withVault([configuration: configuration, vaultSecrets: secrets]) {
                        sh '''
                            echo "$VM_SSH_PRIVATE_KEY_B64" | base64 -d > /tmp/azure_vm_key
                            chmod 600 /tmp/azure_vm_key

                            ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook \
                                -i "${VM_IP}," \
                                -u azureuser \
                                --private-key /tmp/azure_vm_key \
                                -e "dockerhub_user=${DOCKERHUB_USER} image_tag=${IMAGE_TAG}" \
                                ansible/deploy.yml
                        '''
                    }
                }
            }
        }
    }

    post {
        always {
            sh 'rm -f server/.env /tmp/azure_vm_key'
        }
    }
}
