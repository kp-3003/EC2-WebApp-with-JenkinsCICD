#!/bin/bash
# jenkins-setup.sh - Post-Terraform Jenkins configuration guide
# Run this after 'terraform apply' to get Jenkins setup instructions

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TF_DIR="${SCRIPT_DIR}/../terraform"

# Get Terraform outputs
cd "${TF_DIR}"
JENKINS_IP=$(terraform output -raw jenkins_public_ip 2>/dev/null || echo "<run terraform apply first>")
APP_IP=$(terraform output -raw app_public_ip 2>/dev/null || echo "<run terraform apply first>")

cat << EOF
================================================================
  Jenkins Setup Guide - Project 1 EC2 CI/CD
================================================================

STEP 1: Wait for Jenkins to start (~3-5 minutes after terraform apply)

STEP 2: Get the initial admin password
  ssh -i ~/.ssh/id_rsa ec2-user@${JENKINS_IP}
  sudo cat /var/lib/jenkins/secrets/initialAdminPassword

STEP 3: Access Jenkins UI
  Open: http://${JENKINS_IP}:8080
  Enter the initial admin password from Step 2

STEP 4: Install plugins
  - Select "Install suggested plugins"
  - After install, also add these plugins:
    * SSH Agent Plugin
    * NodeJS Plugin
    * Pipeline Plugin (usually pre-installed)

STEP 5: Create admin user
  - Fill in username/password/email
  - Save and continue

STEP 6: Configure Node.js
  - Go to: Manage Jenkins > Tools
  - Scroll to "NodeJS installations"
  - Click "Add NodeJS"
  - Name: NodeJS-20
  - Version: NodeJS 20.x (latest LTS)
  - Save

STEP 7: Add credentials
  a) SSH key for app server:
     - Go to: Manage Jenkins > Credentials > System > Global
     - Click "Add Credentials"
     - Kind: SSH Username with private key
     - ID: app-server-ssh-key
     - Username: ec2-user
     - Private Key: Enter directly (paste your private key)

  b) App server IP:
     - Kind: Secret text
     - ID: app-server-ip
     - Secret: ${APP_IP}

STEP 8: Create Pipeline job
  - Click "New Item"
  - Name: project1-ec2-jenkins
  - Type: Pipeline
  - Pipeline section:
    * Definition: Pipeline script from SCM
    * SCM: Git
    * Repository URL: <your-github-repo-url>
    * Branch: */main
    * Script Path: Jenkinsfile
  - Save

STEP 9: (Optional) Configure GitHub webhook
  - In your GitHub repo: Settings > Webhooks > Add webhook
  - Payload URL: http://${JENKINS_IP}:8080/github-webhook/
  - Content type: application/json
  - Events: Just the push event
  - Active: checked

STEP 10: Run the pipeline!
  - Click "Build Now" on the pipeline job
  - Monitor the build in Blue Ocean or Console Output

================================================================
  Server IPs
  Jenkins: ${JENKINS_IP}
  App:     ${APP_IP}
================================================================
EOF
