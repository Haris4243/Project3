# Project 3: Automated Multi-Tier Application Deployment

A complete deployment pipeline for a microservices-based **Task Manager** application deployed on AWS EC2 using Docker, Terraform, Ansible, Kubernetes (MicroK8s), and CI/CD with GitHub Actions & ArgoCD.

---

## Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                        AWS Cloud                                 │
│  ┌────────────────────────────────────────────────────────────┐  │
│  │                    VPC (10.0.0.0/16)                       │  │
│  │  ┌──────────────────────────────────────────────────────┐  │  │
│  │  │           EC2 Instance (t2.medium)                   │  │  │
│  │  │  ┌────────────────────────────────────────────────┐  │  │  │
│  │  │  │           MicroK8s Cluster                     │  │  │  │
│  │  │  │                                                │  │  │  │
│  │  │  │  ┌──────────┐  ┌──────────┐  ┌─────────────┐  │  │  │  │
│  │  │  │  │ Frontend │  │ Backend  │  │  MongoDB     │  │  │  │  │
│  │  │  │  │ (React)  │→ │ (Express)│→ │  (Database)  │  │  │  │  │
│  │  │  │  │ x2 pods  │  │ x2 pods  │  │  x1 pod+PVC │  │  │  │  │
│  │  │  │  └──────────┘  └──────────┘  └─────────────┘  │  │  │  │
│  │  │  │                                                │  │  │  │
│  │  │  │  ┌──────────────────────────────────────────┐  │  │  │  │
│  │  │  │  │     ArgoCD (GitOps Sync)                 │  │  │  │  │
│  │  │  │  └──────────────────────────────────────────┘  │  │  │  │
│  │  │  └────────────────────────────────────────────────┘  │  │  │
│  │  └──────────────────────────────────────────────────────┘  │  │
│  └────────────────────────────────────────────────────────────┘  │
└──────────────────────────────────────────────────────────────────┘
```

### CI/CD Flow

```
Developer Push → GitHub Actions → Build Docker Images → Push to DockerHub
                                → Update K8s Manifests → ArgoCD Auto-Sync → Live on EC2
```

---

## Microservices

| Service | Technology | Port | Description |
|---------|-----------|------|-------------|
| **Frontend** | React + Nginx | 80 (NodePort: 30080) | Task management UI |
| **Backend** | Node.js + Express | 5000 | REST API (CRUD operations) |
| **MongoDB** | MongoDB 7.0 | 27017 | Data persistence |

---

## Prerequisites

- **AWS Account** with IAM permissions for EC2, VPC, Security Groups
- **AWS CLI** configured (`aws configure`)
- **Terraform** v1.0+ installed ([Download for Windows](https://developer.hashicorp.com/terraform/downloads))
- **Docker Desktop** for Windows ([Download](https://www.docker.com/products/docker-desktop/))
- **WSL (Windows Subsystem for Linux)** — Required for running Ansible
- **Ansible** v2.9+ installed **inside WSL** (see below)
- **DockerHub Account** ([msalmanjaved](https://hub.docker.com/u/msalmanjaved))
- **GitHub Account** with repository: [Salmanjaved03/project3](https://github.com/Salmanjaved03/project3)

### Windows Setup (WSL + Ansible)

Ansible does **not** run natively on Windows. Use WSL:

```powershell
# 1. Install WSL (run PowerShell as Administrator)
wsl --install

# 2. Restart your PC, then open Ubuntu from Start Menu

# 3. Inside WSL Ubuntu, install Ansible:
sudo apt update && sudo apt install -y ansible python3-pip

# 4. Install Terraform inside WSL (so everything runs from one shell):
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install -y terraform

# 5. Configure AWS CLI inside WSL:
sudo apt install -y awscli
aws configure
```

> **Tip**: Run all deployment commands (Terraform, Ansible, SSH) from inside WSL.
> Your Windows files are accessible at `/mnt/c/Users/321ms/Downloads/Project3/`.
> Docker Desktop automatically integrates with WSL — just enable "WSL 2 based engine" in Docker Desktop settings.

---

## Project Structure

```
Project3/
├── README.md                              # This file
├── app/                                   # Application source code
│   ├── frontend/                          # React frontend microservice
│   │   ├── Dockerfile                     # Multi-stage build (Node → Nginx)
│   │   ├── nginx.conf                     # Nginx config with API proxy
│   │   ├── package.json
│   │   └── src/
│   └── backend/                           # Node.js API microservice
│       ├── Dockerfile                     # Node.js Alpine image
│       ├── package.json
│       └── src/
├── terraform/                             # Infrastructure as Code
│   ├── provider.tf                        # AWS provider config
│   ├── variables.tf                       # Input variables
│   ├── main.tf                            # VPC, SG, EC2 resources
│   └── outputs.tf                         # Output values
├── ansible/                               # Configuration Management
│   ├── inventory.ini                      # Target hosts
│   ├── playbook.yml                       # Master playbook
│   └── roles/
│       ├── docker/tasks/main.yml          # Docker CE installation
│       ├── microk8s/tasks/main.yml        # MicroK8s + addons
│       └── argocd/tasks/main.yml          # ArgoCD installation
├── k8s/                                   # Kubernetes Manifests
│   ├── mongodb-pvc.yaml                   # MongoDB storage
│   ├── mongodb-deployment.yaml            # MongoDB pod
│   ├── mongodb-service.yaml               # MongoDB service
│   ├── backend-deployment.yaml            # Backend pods (x2)
│   ├── backend-service.yaml               # Backend service
│   ├── frontend-deployment.yaml           # Frontend pods (x2)
│   └── frontend-service.yaml              # Frontend NodePort service
├── argocd/                                # ArgoCD config
│   └── application.yaml                   # ArgoCD Application CRD
└── .github/
    └── workflows/
        └── ci-cd.yaml                     # GitHub Actions CI pipeline
```

---

## Deployment Steps

### Step 1: Configure Your Settings

The DockerHub username and GitHub repo have already been configured:
- **DockerHub**: `msalmanjaved`
- **GitHub**: `Salmanjaved03/project3`

The only placeholder left to fill after Terraform:

| Placeholder | File | Replace With |
|------------|------|--------------|
| `<EC2_PUBLIC_IP>` | `ansible/inventory.ini` | EC2 IP from `terraform output` |

Also set GitHub repository secrets:
- `DOCKERHUB_USERNAME` — Your DockerHub username
- `DOCKERHUB_TOKEN` — Your DockerHub access token

---

### Step 2: Build & Push Docker Images (Initial)

```bash
# Login to DockerHub
docker login

# Build and push backend
cd app/backend
docker build -t msalmanjaved/taskmanager-backend:latest .
docker push msalmanjaved/taskmanager-backend:latest

# Build and push frontend
cd ../frontend
docker build -t msalmanjaved/taskmanager-frontend:latest .
docker push msalmanjaved/taskmanager-frontend:latest
```

---

### Step 3: Provision Infrastructure with Terraform

```bash
cd terraform

# Initialize Terraform
terraform init

# Preview the infrastructure
terraform plan

# Create the infrastructure
terraform apply -auto-approve

# Note the outputs
terraform output

"""app_url = "http://98.84.111.88:30080"
argocd_url = "http://98.84.111.88:30443"
instance_id = "i-0cf9cbb66dc3eaa7a"
instance_public_ip = "98.84.111.88"
private_key_path = "./project3-key.pem"
ssh_command = "ssh -i project3-key.pem ubuntu@98.84.111.88"
"""
```

---

### Step 4: Configure EC2 with Ansible

```bash
cd ../ansible

# Update inventory.ini with the EC2 IP from Terraform output
# Replace <EC2_PUBLIC_IP> with the actual IP

# Run the playbook
ansible-playbook -i inventory.ini playbook.yml

# This will:
# 1. Install Docker
# 2. Install MicroK8s with addons (dns, storage, ingress, registry)
# 3. Install ArgoCD and expose it on NodePort 30443
```

---

### Step 5: Deploy to Kubernetes (Manual First Deploy)

```bash
# SSH into the EC2 instance
ssh -i terraform/project3-key.pem ubuntu@<EC2_PUBLIC_IP>

# Apply all Kubernetes manifests
microk8s kubectl apply -f k8s/

# Verify all pods are running
microk8s kubectl get pods
microk8s kubectl get services
```

---

### Step 6: Configure ArgoCD for Continuous Deployment

```bash
# Still on the EC2 instance:

# Apply the ArgoCD application config
microk8s kubectl apply -f argocd/application.yaml

# Access ArgoCD UI
# URL: https://<EC2_PUBLIC_IP>:30443
# Username: admin
# Password: (shown during Ansible playbook output)
# Or retrieve it with:
microk8s kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```

---

### Step 7: Verify the Application

- **Application UI**: `http://<EC2_PUBLIC_IP>:30080`
- **ArgoCD Dashboard**: `https://<EC2_PUBLIC_IP>:30443`
- **Backend Health Check**: `http://<EC2_PUBLIC_IP>:30080/api/health` (proxied through Nginx)

---

## CI/CD Workflow

Once everything is set up, the CI/CD pipeline works automatically:

1. **Push code** changes to the `app/` directory on the `main` branch
2. **GitHub Actions** triggers, builds new Docker images with the commit SHA as the tag
3. **Images are pushed** to DockerHub
4. **K8s manifests** are updated with the new image tags and committed back to the repo
5. **ArgoCD detects** the manifest changes and automatically syncs the cluster
6. **New version** is live! 🚀

---

## Cleanup

To avoid AWS charges, destroy the infrastructure when done:

```bash
cd terraform
terraform destroy -auto-approve
```

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Pods stuck in `ImagePullBackOff` | Verify DockerHub images are public or credentials are configured |
| Terraform `apply` fails | Check AWS credentials: `aws sts get-caller-identity` |
| Ansible connection timeout | Ensure Security Group allows SSH (port 22) from your IP |
| ArgoCD sync fails | Check repo URL in `argocd/application.yaml` and ensure it's public |
| MicroK8s not ready | SSH in and run `microk8s status --wait-ready` |

---

## Technologies Used

| Tool | Purpose |
|------|---------|
| **Docker** | Containerization of microservices |
| **Terraform** | Infrastructure as Code (AWS provisioning) |
| **Ansible** | Configuration management (server setup) |
| **MicroK8s** | Lightweight Kubernetes cluster |
| **GitHub Actions** | Continuous Integration (build & push images) |
| **ArgoCD** | Continuous Deployment (GitOps sync) |
| **React** | Frontend UI framework |
| **Node.js/Express** | Backend API framework |
| **MongoDB** | NoSQL database |
| **Nginx** | Web server / reverse proxy |
