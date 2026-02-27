# Architecture Overview

## Infrastructure Layers

### Layer 1: Terraform (IaC)
Provisions all AWS resources via modular Terraform configuration.

| Module | Resources | Purpose |
|--------|-----------|---------|
| networking | VPC, 9 subnets (3 tiers x 3 AZs), NAT, IGW, security groups | Network isolation |
| eks | EKS cluster, managed node groups, OIDC provider, addons | Container orchestration |
| rds | PostgreSQL 16, multi-AZ, encrypted, automated backups | Relational database |
| elasticache | Redis 7, encrypted in transit and at rest | Caching layer |
| s3 | Assets + backups buckets, versioning, lifecycle policies | Object storage |
| ecr | Container registry, image scanning, lifecycle policy | Docker images |
| iam | IRSA roles (cluster-autoscaler, external-secrets, ALB) | Zero-trust pod identity |
| monitoring | CloudWatch log groups, SNS alerts, alarms | Infrastructure monitoring |

### Layer 2: Kubernetes (EKS)
Runs all application workloads with production-grade patterns.

| Component | Tool | Namespace |
|-----------|------|-----------|
| Application | Custom Helm chart | app |
| GitOps | ArgoCD (App of Apps) | argocd |
| Monitoring | kube-prometheus-stack | monitoring |
| Ingress | NGINX Ingress Controller | ingress |
| Secrets | External Secrets Operator | external-secrets |
| Autoscaling | Cluster Autoscaler + HPA | kube-system / app |

### Layer 3: CI/CD (GitHub Actions)

| Workflow | Trigger | Actions |
|----------|---------|---------|
| terraform-plan | PR to main | Plan + tfsec + Infracost |
| terraform-apply | Merge to main | Apply |
| docker-build | Tag push (v*) | Build + Trivy scan + ECR push |
| helm-lint | PR (helm/ changes) | Lint + template |
| destroy | Manual | Destroy with confirmation |

## Security Architecture

1. **Network**: 3-tier subnets (public/private/isolated), security groups, network policies
2. **Identity**: IRSA (OIDC) for pods, IAM roles for services, RBAC for K8s
3. **Secrets**: AWS Secrets Manager + External Secrets Operator (auto-rotation)
4. **Scanning**: tfsec (IaC), Trivy (containers), ECR scan-on-push
5. **Encryption**: At rest (RDS, S3, ElastiCache, EBS) + in transit (TLS)

## Cost Optimization

- Single NAT Gateway in dev/staging (3x savings)
- Smaller instance types in non-prod environments
- S3 lifecycle policies (Standard → IA → Glacier)
- ECR lifecycle (keep last 10 images, expire untagged after 7 days)
- Infracost in CI for cost-aware PR reviews
- Right-sizing dashboard in Grafana
