# Project 1: EC2-Based Web App with Jenkins CI/CD

Deploy a Node.js Express API to AWS EC2 using a Jenkins CI/CD pipeline, with all infrastructure managed by Terraform.

## Architecture

```
┌─────────────┐       push        ┌──────────────────────────────────────────┐
│  Developer   │ ───────────────> │  GitHub Repository                       │
└─────────────┘                   │  - Jenkinsfile                           │
                                  │  - app/ (Express.js API)                 │
                                  │  - terraform/ (Infrastructure)           │
                                  └──────────┬───────────────────────────────┘
                                             │ webhook
                                             ▼
                              ┌──────────────────────────────┐
                              │  Jenkins Server (EC2)         │
                              │  t2.micro - Amazon Linux 2023 │
                              │  Port 8080 - Jenkins UI       │
                              │                               │
                              │  Pipeline:                    │
                              │  1. Checkout                  │
                              │  2. Install Dependencies      │
                              │  3. Lint                      │
                              │  4. Test (Jest)               │
                              │  5. Build tar.gz              │
                              │  6. Deploy via SSH/SCP        │
                              │  7. Health Check              │
                              │  8. Verify Deployment         │
                              │  9. Cleanup                   │
                              └──────────┬───────────────────┘
                                         │ SCP + SSH
                                         ▼
                              ┌──────────────────────────────┐
                              │  App Server (EC2)             │
                              │  t2.micro - Amazon Linux 2023 │
                              │  Port 3000 - Express API      │
                              │  Port 80   - HTTP             │
                              │  PM2 Process Manager          │
                              │                               │
                              │  Endpoints:                   │
                              │  GET /        - Welcome       │
                              │  GET /health  - Health check  │
                              │  GET /api/info   - Build info │
                              │  GET /api/status - System info│
                              └──────────────────────────────┘
```

## Security Groups

```
Jenkins SG                          App SG
┌─────────────────────┐            ┌─────────────────────────┐
│ Inbound:            │            │ Inbound:                │
│  22   (SSH)  - You  │            │  22   (SSH)  - Jenkins  │
│  8080 (HTTP) - You  │            │  80   (HTTP) - All      │
│                     │            │  3000 (HTTP) - All      │
│ Outbound: All       │            │ Outbound: All           │
└─────────────────────┘            └─────────────────────────┘
        │ SSH only from Jenkins SG ──────────┘
```

## Prerequisites

- AWS account (free tier eligible)
- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.0
- [AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) configured with credentials
- SSH key pair (`~/.ssh/id_rsa` and `~/.ssh/id_rsa.pub`)
- Node.js 20+ (for local development)

## Quick Start

### 1. Clone and configure

```bash
git clone <your-repo-url>
cd project1-ec2-jenkins
```

### 2. Deploy infrastructure

```bash
cd terraform
terraform init
terraform plan
terraform apply
```

Terraform outputs will display:
- Jenkins URL (`http://<jenkins-ip>:8080`)
- App URL (`http://<app-ip>:3000`)
- SSH commands for both servers

### 3. Set up Jenkins

Run the interactive setup guide:

```bash
./scripts/jenkins-setup.sh
```

Or follow these steps manually:

1. **Get the initial admin password:**
   ```bash
   ssh -i ~/.ssh/id_rsa ec2-user@<jenkins-ip>
   sudo cat /var/lib/jenkins/secrets/initialAdminPassword
   ```

2. **Open Jenkins UI** at `http://<jenkins-ip>:8080` and complete the setup wizard

3. **Install plugins:** Suggested plugins + SSH Agent + NodeJS

4. **Configure Node.js tool:**
   - Manage Jenkins > Tools > NodeJS installations
   - Name: `NodeJS-20`, Version: 20.x

5. **Add credentials:**
   - SSH key (ID: `app-server-ssh-key`) - your private key for the app server
   - Secret text (ID: `app-server-ip`) - the app server's Elastic IP

6. **Create Pipeline job:**
   - New Item > Pipeline
   - SCM: Git, point to your repo
   - Script Path: `Jenkinsfile`

7. **(Optional) Add GitHub webhook:**
   - Repo Settings > Webhooks > Add
   - URL: `http://<jenkins-ip>:8080/github-webhook/`

### 4. Run the pipeline

Click "Build Now" in Jenkins. The pipeline will:
1. Clone your repo
2. Install npm dependencies
3. Run linting
4. Run Jest tests
5. Build a deployment artifact (tar.gz)
6. Deploy to the app server via SCP/SSH
7. Run health checks
8. Verify the deployment
9. Clean up the workspace

### 5. Verify

```bash
curl http://<app-ip>:3000/health
# {"status":"ok","timestamp":"..."}

curl http://<app-ip>:3000/api/info
# {"app":"project1-ec2-jenkins","version":"1.0.0","buildNumber":"1",...}
```

## Project Structure

```
project1-ec2-jenkins/
├── app/                          # Express.js application
│   ├── src/
│   │   └── index.js              # App routes and middleware
│   ├── test/
│   │   └── app.test.js           # Jest test suite
│   ├── server.js                 # Server entry point
│   └── package.json              # Dependencies and scripts
├── terraform/                    # Infrastructure as Code
│   ├── main.tf                   # Provider, AMI data source, key pair
│   ├── variables.tf              # Input variables
│   ├── outputs.tf                # Output values (IPs, URLs)
│   ├── security-groups.tf        # Jenkins SG + App SG
│   ├── jenkins-server.tf         # Jenkins EC2 + IAM + EIP
│   └── app-server.tf             # App EC2 + EIP
├── scripts/
│   ├── deploy.sh                 # Manual deployment script
│   └── jenkins-setup.sh          # Jenkins setup guide
├── .github/workflows/
│   └── terraform.yml             # GitHub Actions: TF validation + app tests
├── Jenkinsfile                   # CI/CD pipeline (9 stages)
└── README.md
```

## API Endpoints

| Endpoint | Method | Description |
|----------|--------|-------------|
| `/` | GET | Welcome message with available endpoints |
| `/health` | GET | Health check - returns `{"status": "ok"}` |
| `/api/info` | GET | Build info - version, commit, build number |
| `/api/status` | GET | System status - uptime, memory, PID |

## Local Development

```bash
cd app
npm install
npm test          # Run Jest tests
npm start         # Start on port 3000
```

## Manual Deployment

If you need to deploy without Jenkins:

```bash
./scripts/deploy.sh <app-server-ip> [path-to-ssh-key]
```

## Terraform Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `aws_region` | `us-east-1` | AWS region |
| `instance_type` | `t2.micro` | EC2 instance type (free tier) |
| `key_name` | `project1-key` | SSH key pair name |
| `public_key_path` | `~/.ssh/id_rsa.pub` | Path to public SSH key |
| `allowed_ssh_cidr` | `0.0.0.0/0` | CIDR allowed for SSH/Jenkins access |
| `project_name` | `project1-ec2-jenkins` | Resource name prefix |

## Teardown

```bash
cd terraform
terraform destroy
```

## Cost

All resources use AWS free tier eligible instances:
- 2x EC2 t2.micro (750 hrs/month free for 12 months)
- 2x Elastic IPs (free while attached to running instances)
- 2x EBS gp3 volumes (30 GB free tier)
