# Solar System - AWS EKS, Modular Terraform & CI/CD

[![Terraform EKS Infrastructure](https://github.com/mazenwahed0/solar-system-eks/actions/workflows/terraform.yml/badge.svg)](https://github.com/mazenwahed0/solar-system-eks/actions/workflows/terraform.yml)
[![Solar System App CI/CD](https://github.com/mazenwahed0/solar-system-eks/actions/workflows/app-cicd.yml/badge.svg)](https://github.com/mazenwahed0/solar-system-eks/actions/workflows/app-cicd.yml)
![AWS EKS](https://img.shields.io/badge/AWS-EKS-FF9900?logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.10-7B42BC?logo=terraform&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-HPA%20%26%20ALB-326CE5?logo=kubernetes&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Containerized-2496ED?logo=docker&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-18-339933?logo=nodedotjs&logoColor=white)

End-to-end production-style deployment of the **Solar System** Node.js & MongoDB web application on **Amazon EKS**, provisioned with **Modular Terraform** and automated with **GitHub Actions CI/CD**, **Docker**, **AWS Load Balancer Controller (ALB)**, **HPA**, and **Cluster Autoscaler**.

---

## Architecture Overview

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/architecture-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="docs/architecture-light.svg">
  <img alt="Solar System AWS EKS Architecture" src="docs/architecture-light.svg">
</picture>

---

### Traffic & Data Flow

1. **Ingress Traffic:** Users access the application over HTTP (port `80`) via an Internet-facing **AWS Application Load Balancer (ALB)** provisioned automatically by the **AWS Load Balancer Controller** in the Public Subnets.
2. **Direct Pod Routing:** Using `target-type: ip` with the AWS VPC CNI, the ALB routes traffic directly to the **Solar System Pods** (port `3000`) running on Managed Worker Nodes inside Private Subnets.
3. **Outbound Connectivity:** Worker Nodes and Pods connect securely to **MongoDB Atlas** and pull container images from **Docker Hub** through a single **NAT Gateway** in `us-east-1a`.
4. **Autoscaling:** **Metrics Server** feeds CPU/Memory metrics to **HPA** (scales Pods `2 -> 5`), while **Cluster Autoscaler** scales the EKS Managed Node Group (`1 -> 3` `t3.medium` nodes) whenever Pods become unschedulable.

---

## Tech Stack

| Layer                        | Technologies                                                                                                               |
| :--------------------------- | :------------------------------------------------------------------------------------------------------------------------- |
| **Cloud & Networking**       | AWS VPC (`10.0.0.0/16`), Multi-AZ Public/Private Subnets (`/19`), IGW, Single NAT Gateway, ALB                             |
| **Container Orchestration**  | Amazon EKS (`v1.37`), Managed Node Groups (`t3.medium`), HPA (`autoscaling/v2`), Liveness/Readiness Probes                 |
| **EKS Add-ons**              | EKS Pod Identity Agent, AWS Load Balancer Controller, Cluster Autoscaler, Metrics Server                                   |
| **Infrastructure as Code**   | Modular Terraform (`>= 1.10`), AWS Provider (`~> 6.0`), Helm Provider (`~> 3.0`), S3 Native State Locking (`use_lockfile`) |
| **Application & Containers** | Node.js 18 (Alpine), Express, Mongoose, MongoDB Atlas, Docker (layer-cached `Dockerfile`)                                  |
| **CI/CD**                    | GitHub Actions (separated Infrastructure & Application pipelines), Docker Hub                                              |

---

## Project Structure

```text
solar-system-eks/
├── .github/
│   └── workflows/               # Separated Terraform & App CI/CD pipelines
│       ├── terraform.yml
│       └── app-cicd.yml
├── app/                         # Solar System Node.js application & optimized Dockerfile
│   ├── Dockerfile
│   ├── app.js                   # Exposes /live, /ready, /os, and planet API endpoints
│   ├── app-test.js              # Mocha/Chai unit tests
│   └── package.json
├── docs/
│   ├── architecture-light.svg   # System architecture diagram
│   └── architecture-dark.svg
├── k8s/                         # Kubernetes manifests (Namespace, Deployment, Service, Ingress, HPA)
│   ├── namespace.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── ingress.yaml
│   └── hpa.yaml
└── terraform/                   # Modular Infrastructure as Code
    ├── versions.tf              # Terraform >= 1.10, AWS ~> 6.0, Helm ~> 3.0
    ├── backend.tf               # S3 remote state with native lockfile
    ├── providers.tf             # AWS default_tags + Helm v3 provider config
    ├── main.tf                  # Wires vpc, eks, and eks_addons modules
    ├── variables.tf
    ├── terraform.tfvars
    ├── outputs.tf
    └── modules/
        ├── vpc/                 # VPC, IGW, Public/Private Subnets with EKS tags, NAT GW, Route Tables
        ├── eks/                 # EKS Cluster, Managed Node Group, IAM Roles via aws_iam_policy_document
        └── eks-addons/          # Pod Identity Agent, Metrics Server, Cluster Autoscaler, AWS LBC
```

---

## Key Engineering & Security Decisions

- **Custom Terraform Modules:** Built self-contained `vpc`, `eks`, and `eks-addons` modules to maintain full control over AWS networking, IAM trust policies, and EKS add-on dependencies.
- **S3 Native State Locking:** Configured `use_lockfile = true` with `encrypt = true` on Terraform `>= 1.10`, removing the need for a separate DynamoDB lock table.
- **EKS Pod Identity over Legacy IRSA:** Used `eks-pod-identity-agent` with a shared IAM trust policy (`pods.eks.amazonaws.com`) for both Cluster Autoscaler and AWS Load Balancer Controller.
- **Cost-Aware Networking:**
  - Enabled both `endpoint_private_access` and `endpoint_public_access` on the EKS Control Plane so node-to-control-plane traffic stays internal to the VPC, reducing NAT Gateway data processing charges.
  - Used a single NAT Gateway in `us-east-1a` to keep dev/portfolio costs low.
- **Zero Hardcoded Credentials:** Removed all hardcoded MongoDB credentials from `app.js` and `Dockerfile`. Database credentials are injected at runtime via Kubernetes Secrets (`envFrom: secretRef`) populated from GitHub Secrets.
- **Health Probes & ALB Alignment:** Configured Kubernetes `livenessProbe` (`/live`) and `readinessProbe` (`/ready`) alongside ALB `healthcheck-path: /ready` to prevent routing traffic to unready Pods.

---

## Quick Start

### Prerequisites

- **AWS Account** & configured AWS CLI (`aws configure`)
- **Terraform** `>= 1.10.0`
- **kubectl** & **Docker**
- **Node.js** `>= 18` (for local development/testing)
- An existing **S3 Bucket** in `us-east-1` matching `terraform/backend.tf`

### 1. Provision Infrastructure with Terraform

```bash
cd terraform
terraform init
terraform validate
terraform plan
terraform apply
```

After `apply` completes, configure `kubectl` using the Terraform output command:

```bash
aws eks update-kubeconfig --region us-east-1 --name solar-system
kubectl get nodes
kubectl get pods -n kube-system
```

### 2. Run the Application Locally (Optional)

```bash
cd app
npm install

# Set MongoDB Atlas environment variables before running
export MONGO_URI="<your-mongodb-atlas-uri>"
export MONGO_USERNAME="<your-username>"
export MONGO_PASSWORD="<your-password>"

npm test              # Run unit tests
npm run coverage      # Run code coverage
npm start             # Start app on http://localhost:3000
```

### 3. Clean Up Resources (Avoid Ongoing AWS Charges)

```bash
# Delete the Ingress first so AWS LBC cleanly removes the ALB before VPC teardown
kubectl delete -f k8s/ingress.yaml

cd terraform
terraform destroy
```

---

## CI/CD Pipelines (GitHub Actions)

The repository separates infrastructure and application automation into two workflows:

1. **`.github/workflows/terraform.yml`** _(Manual `workflow_dispatch`)_: Runs `fmt`, `init`, `validate`, and executes the selected action (`plan`, `apply`, or `destroy`). On `destroy`, it automatically removes the Kubernetes `Ingress` first so AWS LBC cleanly deletes the ALB before VPC teardown.

2. **`.github/workflows/app-cicd.yml`** _(Push to `main` / `feature/*` on `app/**` or `k8s/**`, or manual)_: Runs Mocha unit tests on Node.js 18, collects `nyc` coverage reports, builds and smoke-tests the Docker container against `/live`, pushes the tagged image to Docker Hub, creates/updates the `mongo-credentials` Kubernetes Secret, and deploys to EKS.

### Required GitHub Configuration (`Settings -> Secrets and variables -> Actions`)

- **Secrets:** `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `DOCKERHUB_TOKEN`, `MONGO_URI`, `MONGO_USERNAME`, `MONGO_PASSWORD`
- **Variables:** `AWS_REGION` (`us-east-1`), `EKS_CLUSTER_NAME` (`solar-system`), `DOCKERHUB_USERNAME`

---

## Future Enhancements (Phase 2)

- **HTTPS & Custom Domain:** Provision an AWS ACM TLS certificate, Route 53 Hosted Zone, and ExternalDNS for automatic HTTPS redirect (`80 -> 443`).
- **AWS WAF:** Attach a Web Application Firewall ACL to the ALB for Layer 7 protection.
- **Amazon ECR:** Migrate container image hosting from Docker Hub to private Amazon ECR repositories (Worker Nodes already include `AmazonEC2ContainerRegistryReadOnly`).
- **AWS Secrets Manager:** Integrate the Secrets Store CSI Driver / External Secrets Operator to sync secrets dynamically into EKS.
- **High Availability VPC:** Upgrade subnet iteration from `count` to `for_each`, add `variable` validation blocks, and enable multi-AZ NAT Gateways (`single_nat_gateway = false`) for production workloads.
