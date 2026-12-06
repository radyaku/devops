pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    environment {
        DOCKER_BUILDKIT = "1"
        IMAGE_NAME = "laravel-vilt"
        DEPLOY_DIR = "/home/radmin/project-devops/laravel-vilt-stack-template"
        HEALTH_URL = "http://127.0.0.1/health"
    }

    stages {
        stage('1. Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_SHORT = sh(script: "git rev-parse --short HEAD", returnStdout: true).trim()
                }
                sh 'echo "Building commit: ${GIT_COMMIT_SHORT}"'
            }
        }

        stage('2. Build Image') {
            steps {
                sh """
                    docker build \
                        -t ${IMAGE_NAME}:${GIT_COMMIT_SHORT} \
                        -t ${IMAGE_NAME}:latest .
                """
            }
        }

        stage('3. Deploy') {
            steps {
                sh """
                    cp docker-compose.yml ${DEPLOY_DIR}/docker-compose.yml
                    mkdir -p ${DEPLOY_DIR}/docker/nginx
                    cp docker/nginx/default.conf ${DEPLOY_DIR}/docker/nginx/default.conf

                    cd ${DEPLOY_DIR}
                    docker compose up -d --no-build
                    docker compose exec -T app php artisan migrate --force
                    docker compose exec -T app php artisan optimize:clear
                """
            }
        }

        stage('4. Smoke Test') {
            steps {
                sh """
                    sleep 5
                    curl -fsS ${HEALTH_URL}
                """
            }
        }
    }

    post {
        always {
            sh 'docker image prune -f --filter "until=1h" || true'
        }
    }
}
