#!/bin/bash
# deploy.sh - Manual deployment script for the app server
# Usage: ./scripts/deploy.sh <app-server-ip> [ssh-key-path]

set -euo pipefail

APP_SERVER_IP="${1:?Usage: $0 <app-server-ip> [ssh-key-path]}"
SSH_KEY="${2:-~/.ssh/id_rsa}"
APP_DIR="/home/ec2-user/app"
ARTIFACT="app-deploy.tar.gz"

echo "=== Deploying to ${APP_SERVER_IP} ==="

# Build artifact
echo "[1/4] Building artifact..."
cd "$(dirname "$0")/../app"
tar -czf "/tmp/${ARTIFACT}" \
    --exclude='node_modules' \
    --exclude='test' \
    --exclude='.eslintrc*' \
    .

# Copy to server
echo "[2/4] Copying artifact to server..."
scp -i "${SSH_KEY}" -o StrictHostKeyChecking=no \
    "/tmp/${ARTIFACT}" "ec2-user@${APP_SERVER_IP}:/tmp/"

# Deploy on server
echo "[3/4] Deploying on server..."
ssh -i "${SSH_KEY}" -o StrictHostKeyChecking=no "ec2-user@${APP_SERVER_IP}" << REMOTE
    set -e
    mkdir -p ${APP_DIR}
    tar -xzf /tmp/${ARTIFACT} -C ${APP_DIR}
    rm /tmp/${ARTIFACT}
    cd ${APP_DIR}
    npm install --production
    pm2 describe app > /dev/null 2>&1 && pm2 restart app || pm2 start server.js --name app
    pm2 save
REMOTE

# Health check
echo "[4/4] Running health check..."
sleep 5
HEALTH=$(curl -sf "http://${APP_SERVER_IP}:3000/health" 2>&1) || {
    echo "ERROR: Health check failed!"
    exit 1
}
echo "Health check response: ${HEALTH}"

# Cleanup
rm -f "/tmp/${ARTIFACT}"

echo ""
echo "=== Deployment successful ==="
echo "App URL: http://${APP_SERVER_IP}:3000"
