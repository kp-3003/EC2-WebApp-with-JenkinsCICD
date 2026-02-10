pipeline {
    agent any

    environment {
        APP_SERVER_IP  = credentials('app-server-ip')
        APP_SERVER_KEY = credentials('app-server-ssh-key')
        APP_DIR        = '/home/ec2-user/app'
        APP_PORT       = '3000'
    }

    tools {
        nodejs 'NodeJS-20'
    }

    options {
        timeout(time: 15, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    env.GIT_COMMIT_SHORT = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.GIT_COMMIT_MSG   = sh(script: 'git log -1 --pretty=%B', returnStdout: true).trim()
                }
                echo "Building commit: ${env.GIT_COMMIT_SHORT} - ${env.GIT_COMMIT_MSG}"
            }
        }

        stage('Install Dependencies') {
            steps {
                dir('app') {
                    sh 'npm ci'
                }
            }
        }

        stage('Lint') {
            steps {
                dir('app') {
                    sh 'npm run lint || echo "Lint warnings found (non-blocking)"'
                }
            }
        }

        stage('Test') {
            steps {
                dir('app') {
                    sh 'npm test'
                }
            }
            post {
                always {
                    echo 'Test stage completed'
                }
            }
        }

        stage('Build Artifact') {
            steps {
                dir('app') {
                    sh '''
                        echo "Creating deployment artifact..."
                        tar -czf ../app-${BUILD_NUMBER}.tar.gz \
                            --exclude='node_modules' \
                            --exclude='test' \
                            --exclude='.eslintrc*' \
                            .
                    '''
                }
                archiveArtifacts artifacts: "app-${BUILD_NUMBER}.tar.gz", fingerprint: true
            }
        }

        stage('Deploy') {
            steps {
                sshagent(credentials: ['app-server-ssh-key']) {
                    sh """
                        echo "Deploying build #${BUILD_NUMBER} to ${APP_SERVER_IP}..."

                        # Copy artifact to app server
                        scp -o StrictHostKeyChecking=no \
                            app-${BUILD_NUMBER}.tar.gz \
                            ec2-user@${APP_SERVER_IP}:/tmp/

                        # Execute remote deployment
                        ssh -o StrictHostKeyChecking=no ec2-user@${APP_SERVER_IP} << 'DEPLOY_SCRIPT'
                            set -e

                            # Backup current version
                            if [ -f ${APP_DIR}/package.json ]; then
                                cp -r ${APP_DIR} ${APP_DIR}.backup
                            fi

                            # Extract new version
                            mkdir -p ${APP_DIR}
                            tar -xzf /tmp/app-${BUILD_NUMBER}.tar.gz -C ${APP_DIR}
                            rm /tmp/app-${BUILD_NUMBER}.tar.gz

                            # Install production dependencies
                            cd ${APP_DIR}
                            export BUILD_NUMBER=${BUILD_NUMBER}
                            export GIT_COMMIT=${GIT_COMMIT_SHORT}
                            npm install --production

                            # Restart app with PM2
                            pm2 describe app > /dev/null 2>&1 && pm2 restart app || pm2 start server.js --name app
                            pm2 save
DEPLOY_SCRIPT
                    """
                }
            }
        }

        stage('Health Check') {
            steps {
                script {
                    def maxRetries = 5
                    def retryDelay = 10
                    def healthy = false

                    for (int i = 0; i < maxRetries; i++) {
                        try {
                            def response = sh(
                                script: "curl -sf http://${APP_SERVER_IP}:${APP_PORT}/health",
                                returnStdout: true
                            ).trim()
                            echo "Health check response: ${response}"
                            healthy = true
                            break
                        } catch (Exception e) {
                            echo "Health check attempt ${i + 1}/${maxRetries} failed. Retrying in ${retryDelay}s..."
                            sleep(retryDelay)
                        }
                    }

                    if (!healthy) {
                        error('Health check failed after all retries. Deployment may have issues.')
                    }
                }
            }
        }

        stage('Verify Deployment') {
            steps {
                sh """
                    echo "=== Deployment Verification ==="
                    echo "App URL: http://${APP_SERVER_IP}:${APP_PORT}"
                    curl -sf http://${APP_SERVER_IP}:${APP_PORT}/api/info | python3 -m json.tool
                """
            }
        }

        stage('Cleanup') {
            steps {
                sh "rm -f app-${BUILD_NUMBER}.tar.gz"
                echo "Workspace cleaned"
            }
        }
    }

    post {
        success {
            echo """
            ===================================
            DEPLOYMENT SUCCESSFUL
            ===================================
            Build:   #${BUILD_NUMBER}
            Commit:  ${env.GIT_COMMIT_SHORT}
            App URL: http://${APP_SERVER_IP}:${APP_PORT}
            ===================================
            """
        }
        failure {
            echo """
            ===================================
            DEPLOYMENT FAILED
            ===================================
            Build:  #${BUILD_NUMBER}
            Commit: ${env.GIT_COMMIT_SHORT}
            Check console output for details.
            ===================================
            """
            // Rollback on failure
            sshagent(credentials: ['app-server-ssh-key']) {
                sh """
                    ssh -o StrictHostKeyChecking=no ec2-user@${APP_SERVER_IP} << 'ROLLBACK'
                        if [ -d ${APP_DIR}.backup ]; then
                            echo "Rolling back to previous version..."
                            rm -rf ${APP_DIR}
                            mv ${APP_DIR}.backup ${APP_DIR}
                            cd ${APP_DIR}
                            pm2 restart app
                            echo "Rollback complete"
                        fi
ROLLBACK
                """ ?: echo('No rollback needed or rollback skipped')
            }
        }
        always {
            cleanWs()
        }
    }
}
