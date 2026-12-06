pipeline {
    agent any

    options {
        disableConcurrentBuilds()
    }

    environment {
        REGISTRY = "ghcr.io"
        IMAGE_NAME = "ghcr.io/radyaku/laravel-vilt"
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
                sh 'echo "Memproses Commit SHA: ${GIT_COMMIT_SHORT}"'
            }
        }

        stage('2. Quality Gates (Lint, Test, Audit)') {
            steps {
                sh """
                    docker run --rm -v composer_bin:/cbin composer:2 cp /usr/bin/composer /cbin/composer

                    docker run --rm \
                        -u \$(id -u):\$(id -g) \
                        -e HOME=/tmp \
                        -e COMPOSER_HOME=/tmp/.composer \
                        -e APP_ENV=testing \
                        -e APP_KEY=base64:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA= \
                        -e DB_CONNECTION=sqlite \
                        -e DB_DATABASE=:memory: \
                        -v "${WORKSPACE}:/app" \
                        -v composer_bin:/cbin:ro \
                        -w /app \
                        php:8.3-cli-alpine sh -c "
                            /cbin/composer install --no-interaction --prefer-dist &&
                            ./vendor/bin/pint --test &&
                            php artisan test &&
                            /cbin/composer audit --no-interaction
                        "
                """
            }
        }

        stage('3. Build & Push to Registry') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'ghcr-cred', usernameVariable: 'GHCR_USER', passwordVariable: 'GHCR_PASS')]) {
                    sh """
                        echo "\${GHCR_PASS}" | docker login ${REGISTRY} -u "\${GHCR_USER}" --password-stdin
                        docker build -t ${IMAGE_NAME}:${GIT_COMMIT_SHORT} -t ${IMAGE_NAME}:latest .
                        docker push ${IMAGE_NAME}:${GIT_COMMIT_SHORT}
                        docker push ${IMAGE_NAME}:latest
                        docker logout ${REGISTRY}
                    """
                }
            }
        }

        stage('4. Deploy on VM (Pull Only)') {
            steps {
                withCredentials([usernamePassword(credentialsId: 'ghcr-cred', usernameVariable: 'GHCR_USER', passwordVariable: 'GHCR_PASS')]) {
                    sh """
                        cp docker-compose.yml ${DEPLOY_DIR}/docker-compose.yml
                        mkdir -p ${DEPLOY_DIR}/docker/nginx
                        cp docker/nginx/default.conf ${DEPLOY_DIR}/docker/nginx/default.conf

                        cd ${DEPLOY_DIR}
                        grep -q "^APP_VERSION=" .env && sed -i "s|^APP_VERSION=.*|APP_VERSION=${GIT_COMMIT_SHORT}|" .env || echo "APP_VERSION=${GIT_COMMIT_SHORT}" >> .env

                        echo "\${GHCR_PASS}" | docker login ${REGISTRY} -u "\${GHCR_USER}" --password-stdin
                        docker compose pull app
                        docker compose up -d --no-build
                        docker logout ${REGISTRY}

                        docker compose exec -T app php artisan migrate --force
                        docker compose exec -T app php artisan optimize:clear
                    """
                }
            }
        }

        stage('5. Smoke Test') {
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