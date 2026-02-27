# cloud-infra-iac

> Production-grade AWS infrastructure provisioned entirely as code — Terraform, EKS, Helm, ArgoCD, Prometheus, Grafana, GitHub Actions CI/CD.

## Architecture

```
GitHub Actions CI/CD
  │ (Terraform Plan/Apply, Docker Build, Helm Lint, tfsec, Trivy, Infracost)
  │
  ▼
Terraform (IaC Layer)
  ├── networking   → VPC, 3-tier subnets (public/private/isolated), 3 AZs, NAT, IGW
  ├── eks          → EKS cluster, managed node groups, OIDC, addons
  ├── rds          → PostgreSQL (multi-AZ), encrypted, automated backups
  ├── elasticache  → Redis cluster, encryption in transit
  ├── s3           → Buckets with lifecycle policies, SSE encryption
  ├── ecr          → Container registry, image scanning, lifecycle rules
  ├── iam          → IRSA roles (OIDC), least-privilege policies
  └── monitoring   → CloudWatch log groups, SNS alerts, alarms
  │
  ▼ provisions
AWS Cloud
  ┌─────────────── VPC ────────────────┐
  │  Public Subnets (3 AZs)           │
  │  ├── NAT Gateway                   │
  │  └── ALB (Ingress)                 │
  │                                    │
  │  Private Subnets (3 AZs)          │
  │  ├── EKS Cluster                   │
  │  ├── EKS Node Groups               │
  │  └── RDS PostgreSQL                │
  │                                    │
  │  Isolated Subnets (3 AZs)         │
  │  └── ElastiCache Redis             │
  └────────────────────────────────────┘
  │
  ▼ runs on
Kubernetes (EKS)
  ├── ArgoCD          → GitOps controller (App of Apps pattern)
  ├── sample-app      → Express + TypeScript (Helm chart)
  ├── Prometheus       → Metrics collection + alerting
  ├── Grafana          → Dashboards (cluster, app, nodes, cost)
  ├── NGINX Ingress    → TLS termination, routing
  ├── External Secrets → AWS Secrets Manager → K8s Secrets
  └── Cluster Autoscaler → Node auto-scaling
```

## Tech Stack

| Category | Technology |
|----------|-----------|
| IaC | Terraform (HCL) |
| Cloud | AWS (VPC, EKS, RDS, ElastiCache, S3, ECR, IAM, CloudWatch, SNS) |
| Container Orchestration | Kubernetes (EKS) |
| Package Manager | Helm |
| GitOps | ArgoCD |
| CI/CD | GitHub Actions |
| Monitoring | Prometheus + Grafana + CloudWatch |
| Alerting | AlertManager + SNS |
| Security Scanning | tfsec (IaC) + Trivy (containers) |
| Cost Estimation | Infracost |
| Secrets | AWS Secrets Manager + External Secrets Operator |
| Ingress | NGINX Ingress Controller |
| Sample App | Node.js + Express + TypeScript |

## Quick Start

### Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.7
- [AWS CLI](https://aws.amazon.com/cli/) configured with credentials
- [kubectl](https://kubernetes.io/docs/tasks/tools/)
- [Helm](https://helm.sh/docs/intro/install/) >= 3.14
- [Docker](https://docs.docker.com/get-docker/)

### 1. Setup Terraform Backend

```bash
./scripts/setup-backend.sh
```

### 2. Provision Infrastructure

```bash
make init
make plan ENV=dev
make apply ENV=dev
```

### 3. Connect to EKS Cluster

```bash
make connect ENV=dev
```

### 4. Bootstrap ArgoCD

```bash
make argocd-bootstrap
```

### 5. Access Dashboards

```bash
make port-forward
```

| Service | URL |
|---------|-----|
| Sample App | http://localhost:8080 |
| Grafana | http://localhost:3000 |
| ArgoCD | http://localhost:8443 |
| Prometheus | http://localhost:9090 |

### Local Development (No AWS Required)

```bash
make docker-run
```

## Project Structure

```
cloud-infra-iac/
├── terraform/              # Infrastructure as Code
│   ├── modules/            # Reusable Terraform modules
│   │   ├── networking/     # VPC, subnets, NAT, security groups
│   │   ├── eks/            # EKS cluster, node groups, addons
│   │   ├── rds/            # PostgreSQL (multi-AZ)
│   │   ├── elasticache/    # Redis cluster
│   │   ├── s3/             # S3 buckets
│   │   ├── ecr/            # Container registry
│   │   ├── iam/            # IAM roles, IRSA
│   │   └── monitoring/     # CloudWatch, SNS
│   └── environments/       # Per-env variable files
├── kubernetes/             # K8s manifests
│   ├── argocd/             # ArgoCD setup + applications
│   ├── base/               # Namespaces, RBAC, network policies
│   └── apps/               # Application manifests
├── helm/                   # Helm charts
│   ├── sample-app/         # Custom app chart
│   └── monitoring/         # Prometheus + Grafana config
├── docker/                 # Dockerfiles + local dev
├── .github/workflows/      # CI/CD pipelines
├── scripts/                # Utility scripts
└── docs/                   # ADRs + runbooks
```

## Environment Sizing

| Resource | Dev | Staging | Prod |
|----------|-----|---------|------|
| EKS Nodes | 2x t3.medium | 2x t3.large | 3x t3.xlarge |
| RDS | db.t3.micro | db.t3.small | db.r6g.large (Multi-AZ) |
| ElastiCache | cache.t3.micro | cache.t3.small | cache.r6g.large |
| NAT Gateway | 1 | 1 | 3 (per AZ) |
| App Replicas | 1-2 | 2-3 | 2-10 (HPA) |

## Key Design Decisions

| Decision | Choice | Reasoning |
|----------|--------|-----------|
| Cloud Provider | AWS | Most demanded in job market, largest service catalog |
| IaC | Terraform | Multi-cloud capable, HCL is industry standard |
| State Backend | S3 + DynamoDB | State locking prevents concurrent corruption |
| Environments | tfvars per env | Clearer than workspaces, each env explicit |
| K8s | EKS (managed) | Reduces ops burden, native IAM integration |
| Pod Identity | IRSA (OIDC) | Zero-trust, no static credentials |
| GitOps | ArgoCD | CNCF graduated, App of Apps pattern, better UI |
| Secrets | External Secrets + Secrets Manager | Auto-rotation, centralized management |
| Monitoring | kube-prometheus-stack | All-in-one Prometheus + Grafana + AlertManager |
| Ingress | NGINX Ingress | Battle-tested, rich annotation support |
| Registry | ECR | AWS-native, IAM auth, scan on push |
| Cost | Infracost in CI | PR comments show cost impact before merge |
| Security | tfsec + Trivy | IaC + container vulnerability scanning |

## CI/CD Pipelines

| Workflow | Trigger | Actions |
|----------|---------|---------|
| `terraform-plan` | PR to main | `terraform plan` + tfsec scan + Infracost estimate |
| `terraform-apply` | Merge to main | `terraform apply` (auto-approve for dev) |
| `docker-build` | Tag push | Build, Trivy scan, push to ECR |
| `helm-lint` | PR (helm/ changes) | Helm lint + template validation |
| `destroy` | Manual trigger | `terraform destroy` with confirmation |

## Monitoring & Alerting

### Grafana Dashboards

- **Cluster Overview** — node count, pod status, resource utilization
- **Application Metrics** — request rate, error rate, latency (p50/p95/p99)
- **Node Resources** — CPU, memory, disk per node
- **Cost Overview** — resource usage vs. requests (right-sizing)

### Alert Rules

- **Pod Alerts** — CrashLoopBackOff, OOMKilled, high restart count
- **Node Alerts** — CPU > 85%, memory > 90%, disk pressure
- **App Alerts** — error rate > 1%, latency p99 > 500ms
- **Infra Alerts** — RDS connections > 80%, Redis memory > 75%

## Documentation

- [Architecture Decisions](docs/architecture.md)
- [ADRs](docs/adr/)
- **Runbooks:**
  - [Deploy New Version](docs/runbooks/deploy-new-version.md)
  - [Rollback](docs/runbooks/rollback.md)
  - [Scale Cluster](docs/runbooks/scale-cluster.md)
  - [Disaster Recovery](docs/runbooks/disaster-recovery.md)
  - [Rotate Secrets](docs/runbooks/rotate-secrets.md)

## License

MIT
