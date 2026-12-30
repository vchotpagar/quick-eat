pipeline {
    agent any

    environment {
        AWS_REGION     = 'ap-south-1'
        ECR_REPO       = '<AWS_ACCOUNT_ID>.dkr.ecr.ap-south-1.amazonaws.com/quick-eat-prod'
        EKS_CLUSTER    = 'quick-eat-prod-eks'
        IMAGE_TAG      = "${BUILD_NUMBER}"
    }

    stages {
        stage('1. Checkout Code') {
            steps {
                checkout scm
            }
        }

        stage('2. SonarQube Code Quality') {
            steps {
                withSonarQubeEnv('SonarQube') {
                    sh 'sonar-scanner -Dsonar.projectKey=quick-eat -Dsonar.sources=app/src'
                }
            }
        }

        stage('3. Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    waitForQualityGate abortPipeline: true
                }
            }
        }

        stage('4. Trivy FS Scan') {
            steps {
                sh 'trivy fs --severity HIGH,CRITICAL --exit-code 0 app/'
            }
        }

        stage('5. Build Docker Image') {
            steps {
                dir('app') {
                    sh "docker build -t quick-eat-backend:${IMAGE_TAG} ."
                }
            }
        }

        stage('6. Trivy Image Scan') {
            steps {
                sh "trivy image --severity CRITICAL --exit-code 1 quick-eat-backend:${IMAGE_TAG}"
            }
        }

        stage('7. Push to Amazon ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REPO}
                    docker tag quick-eat-backend:${IMAGE_TAG} ${ECR_REPO}:${IMAGE_TAG}
                    docker tag quick-eat-backend:${IMAGE_TAG} ${ECR_REPO}:latest
                    docker push ${ECR_REPO}:${IMAGE_TAG}
                    docker push ${ECR_REPO}:latest
                """
            }
        }

        stage('8. Deploy to Amazon EKS') {
            steps {
                sh """
                    aws eks update-kubeconfig --region ${AWS_REGION} --name ${EKS_CLUSTER}
                    kubectl create namespace quick-eat --dry-run=client -o yaml | kubectl apply -f -
                    sed -i 's|<ECR_IMAGE_URL>:latest|${ECR_REPO}:${IMAGE_TAG}|g' k8s/deployment.yaml
                    kubectl apply -f k8s/deployment.yaml
                    kubectl apply -f k8s/service.yaml
                    kubectl apply -f k8s/hpa.yaml
                    kubectl rollout status deployment/quick-eat-backend -n quick-eat
                """
            }
        }
    }

    post {
        always {
            sh 'docker system prune -f || true'
        }
    }
}