# cloud-infra-iac — Implementation Plan

## Context

Project 3 from the 10-projects-plan: **Infrastructure as Code (DevOps)**. This fills the DevOps/infrastructure gap in the portfolio. The project demonstrates senior-level cloud infrastructure provisioning, Kubernetes orchestration, GitOps, CI/CD automation, monitoring, and security — all as code.

**Repo name:** `cloud-infra-iac`
**Target:** AWS (most in-demand in job market)

---

## Architecture Overview

```
                    ┌─────────────────────────────────────────┐
                    │            GitHub Actions CI/CD          │
                    │  (Terraform Plan/Apply, Docker, Helm,    │
                    │   tfsec, trivy, infracost)               │
                    └──────────────┬──────────────────────────┘
                                   │
                    ┌──────────────▼──────────────────────────┐
                    │         Terraform (IaC Layer)            │
                    │                                          │
                    │  Modules:                                │
                    │  ├── networking (VPC, subnets, NAT, IGW) │
                    │  ├── eks (EKS cluster, node groups)      │
                    │  ├── rds (PostgreSQL, multi-AZ)          │
                    │  ├── s3 (buckets, lifecycle policies)    │
                    │  ├── ecr (container registry)            │
                    │  ├── iam (roles, policies, OIDC)         │
                    │  └── monitoring (CloudWatch, SNS alerts) │
                    └──────────────┬──────────────────────────┘
                                   │ provisions
                    ┌──────────────▼──────────────────────────┐
                    │              AWS Cloud                    │
                    │                                          │
                    │  ┌─────────── VPC ───────────────────┐   │
                    │  │  Public Subnets (3 AZs)           │   │
                    │  │  ├── NAT Gateway                   │   │
                    │  │  └── ALB (Ingress)                 │   │
                    │  │                                    │   │
                    │  │  Private Subnets (3 AZs)          │   │
                    │  │  ├── EKS Cluster (Control Plane)  │   │
                    │  │  ├── EKS Node Group (Workers)     │   │
                    │  │  └── RDS PostgreSQL (Multi-AZ)    │   │
                    │  │                                    │   │
                    │  │  Isolated Subnets (3 AZs)         │   │
                    │  │  └── ElastiCache Redis             │   │
                    │  └────────────────────────────────────┘   │
                    │                                          │
                    │  S3 (Terraform state, app assets)        │
                    │  ECR (Container images)                  │
                    │  Secrets Manager                         │
                    │  CloudWatch + SNS (Alerts)               │
                    └──────────────────────────────────────────┘
                                   │
                    ┌──────────────▼──────────────────────────┐
                    │        Kubernetes (EKS) Layer            │
                    │                                          │
                    │  ArgoCD (GitOps Controller)              │
                    │  ├── Syncs from Git → K8s automatically  │
                    │  │                                       │
                    │  Namespaces:                             │
                    │  ├── app          (sample application)   │
                    │  ├── monitoring   (Prometheus + Grafana) │
                    │  ├── argocd      (GitOps controller)    │
                    │  └── ingress     (NGINX Ingress)        │
                    │                                          │
                    │  Helm Charts:                            │
                    │  ├── sample-app (custom chart)           │
                    │  ├── kube-prometheus-stack               │
                    │  ├── argocd                              │
                    │  ├── ingress-nginx                       │
                    │  ├── external-secrets                    │
                    │  └── cluster-autoscaler                  │
                    └──────────────────────────────────────────┘
```

---

## Project Structure

```
cloud-infra-iac/
├── README.md
├── .gitignore
├── .editorconfig
│
├── terraform/
│   ├── backend.tf                    # S3 + DynamoDB remote state config
│   ├── provider.tf                   # AWS provider + version constraints
│   ├── main.tf                       # root module, orchestrates all modules
│   ├── variables.tf                  # root-level input variables
│   ├── outputs.tf                    # root-level outputs (cluster endpoint, RDS, etc.)
│   ├── locals.tf                     # computed values, common tags
│   ├── versions.tf                   # terraform + provider version constraints
│   │
│   ├── environments/
│   │   ├── dev.tfvars                # dev environment variable values
│   │   ├── staging.tfvars            # staging environment variable values
│   │   └── prod.tfvars               # production environment variable values
│   │
│   └── modules/
│       ├── networking/
│       │   ├── main.tf               # VPC, subnets (public/private/isolated), NAT, IGW
│       │   ├── variables.tf
│       │   ├── outputs.tf            # vpc_id, subnet_ids, etc.
│       │   └── security-groups.tf    # SG for EKS, RDS, Redis, ALB
│       │
│       ├── eks/
│       │   ├── main.tf               # EKS cluster, managed node groups
│       │   ├── variables.tf
│       │   ├── outputs.tf            # cluster_endpoint, cluster_ca, oidc_provider_arn
│       │   ├── addons.tf             # EKS addons (CoreDNS, kube-proxy, vpc-cni, ebs-csi)
│       │   └── iam.tf                # cluster role, node role, OIDC provider
│       │
│       ├── rds/
│       │   ├── main.tf               # RDS PostgreSQL instance, subnet group, parameter group
│       │   ├── variables.tf
│       │   └── outputs.tf            # endpoint, port, db_name
│       │
│       ├── elasticache/
│       │   ├── main.tf               # ElastiCache Redis cluster, subnet group
│       │   ├── variables.tf
│       │   └── outputs.tf            # endpoint, port
│       │
│       ├── s3/
│       │   ├── main.tf               # S3 buckets (state, assets), lifecycle rules, encryption
│       │   ├── variables.tf
│       │   └── outputs.tf
│       │
│       ├── ecr/
│       │   ├── main.tf               # ECR repositories, lifecycle policies, image scanning
│       │   ├── variables.tf
│       │   └── outputs.tf            # repository_urls
│       │
│       ├── iam/
│       │   ├── main.tf               # IAM roles for EKS service accounts (IRSA)
│       │   ├── variables.tf
│       │   ├── outputs.tf
│       │   ├── policies/
│       │   │   ├── cluster-autoscaler.json
│       │   │   ├── external-secrets.json
│       │   │   ├── alb-controller.json
│       │   │   └── ebs-csi-driver.json
│       │   └── irsa.tf               # IAM Roles for Service Accounts (OIDC)
│       │
│       └── monitoring/
│           ├── main.tf               # CloudWatch log groups, SNS topics, alarms
│           ├── variables.tf
│           ├── outputs.tf
│           └── alarms.tf             # CPU, memory, RDS connections, unhealthy targets
│
├── kubernetes/
│   ├── argocd/
│   │   ├── install.yaml              # ArgoCD installation manifest
│   │   ├── argocd-cm.yaml            # ArgoCD ConfigMap (repo config, SSO)
│   │   ├── app-of-apps.yaml          # App of Apps pattern — root application
│   │   └── applications/
│   │       ├── sample-app.yaml       # ArgoCD Application for sample app
│   │       ├── monitoring.yaml       # ArgoCD Application for monitoring stack
│   │       ├── ingress.yaml          # ArgoCD Application for ingress-nginx
│   │       └── external-secrets.yaml # ArgoCD Application for external-secrets
│   │
│   ├── base/
│   │   ├── namespaces.yaml           # namespace definitions
│   │   ├── resource-quotas.yaml      # per-namespace resource limits
│   │   ├── limit-ranges.yaml         # default container limits
│   │   ├── network-policies.yaml     # namespace-level network isolation
│   │   └── rbac.yaml                 # ClusterRoles, RoleBindings
│   │
│   └── apps/
│       └── sample-app/
│           ├── deployment.yaml        # 2 replicas, rolling update, probes
│           ├── service.yaml           # ClusterIP
│           ├── ingress.yaml           # NGINX ingress rules
│           ├── hpa.yaml               # HPA (CPU 70%, 2-10 pods)
│           ├── pdb.yaml               # PodDisruptionBudget (minAvailable: 1)
│           ├── configmap.yaml         # non-sensitive config
│           ├── external-secret.yaml   # ExternalSecret → AWS Secrets Manager
│           └── service-account.yaml   # annotated with IRSA role ARN
│
├── helm/
│   ├── sample-app/
│   │   ├── Chart.yaml
│   │   ├── values.yaml               # default values
│   │   ├── values-dev.yaml           # dev overrides
│   │   ├── values-staging.yaml       # staging overrides
│   │   ├── values-prod.yaml          # prod overrides
│   │   └── templates/
│   │       ├── _helpers.tpl
│   │       ├── deployment.yaml
│   │       ├── service.yaml
│   │       ├── ingress.yaml
│   │       ├── hpa.yaml
│   │       ├── pdb.yaml
│   │       ├── configmap.yaml
│   │       ├── serviceaccount.yaml
│   │       ├── external-secret.yaml
│   │       └── tests/
│   │           └── test-connection.yaml
│   │
│   └── monitoring/
│       ├── kube-prometheus-values.yaml   # Prometheus + Grafana config
│       ├── dashboards/
│       │   ├── cluster-overview.json     # K8s cluster health
│       │   ├── application-metrics.json  # app request rate, errors, latency
│       │   ├── node-resources.json       # node CPU, memory, disk
│       │   └── cost-overview.json        # resource usage vs requests
│       └── alerting/
│           ├── pod-alerts.yaml           # CrashLoopBackOff, OOMKilled, restarts
│           ├── node-alerts.yaml          # high CPU, memory, disk pressure
│           ├── app-alerts.yaml           # high error rate, latency SLO breach
│           └── infra-alerts.yaml         # RDS connections, Redis memory
│
├── docker/
│   ├── sample-app/
│   │   ├── Dockerfile                # multi-stage Node.js build
│   │   ├── .dockerignore
│   │   └── src/
│   │       ├── index.ts              # Express health + info endpoints
│   │       ├── package.json
│   │       └── tsconfig.json
│   │
│   └── docker-compose.local.yaml     # local dev: PostgreSQL, Redis, app
│
├── .github/
│   └── workflows/
│       ├── terraform-plan.yaml       # PR → terraform plan + tfsec + infracost
│       ├── terraform-apply.yaml      # merge to main → terraform apply
│       ├── docker-build.yaml         # build, scan (trivy), push to ECR
│       ├── helm-lint.yaml            # helm lint + template validation
│       └── destroy.yaml              # manual trigger → terraform destroy
│
├── scripts/
│   ├── setup-backend.sh              # create S3 bucket + DynamoDB for TF state
│   ├── connect-cluster.sh            # aws eks update-kubeconfig helper
│   ├── port-forward.sh               # port-forward Grafana, ArgoCD, app
│   ├── bootstrap-argocd.sh           # install ArgoCD + configure app-of-apps
│   └── cleanup.sh                    # tear down all resources
│
├── docs/
│   ├── architecture.md               # detailed architecture decisions
│   ├── runbooks/
│   │   ├── deploy-new-version.md     # step-by-step deployment
│   │   ├── rollback.md               # how to rollback via ArgoCD
│   │   ├── scale-cluster.md          # manual + auto scaling
│   │   ├── disaster-recovery.md      # RDS restore, EKS recreation
│   │   └── rotate-secrets.md         # secret rotation procedure
│   └── adr/
│       ├── 001-aws-over-gcp.md
│       ├── 002-eks-over-kops.md
│       ├── 003-argocd-over-flux.md
│       ├── 004-external-secrets-over-sealed.md
│       └── 005-env-dirs-over-workspaces.md
│
└── Makefile                          # convenience commands
```

---

## Phase-by-Phase Implementation

---

### Phase 1 — Project Scaffolding & Terraform Backend
**Goal:** Initialize repo, configure Terraform remote state, establish project conventions.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 1 | `feat/project-scaffolding` | `chore: initialize repo with .gitignore and .editorconfig` | Root project files, README skeleton, Makefile |
| 2 | `feat/terraform-backend` | `feat: add S3 + DynamoDB remote state backend` | S3 bucket, DynamoDB lock table, backend.tf, provider.tf, versions.tf |
| 3 | `feat/setup-scripts` | `feat: add backend setup and cluster connect scripts` | scripts/setup-backend.sh, scripts/connect-cluster.sh |

**Proves:** Terraform remote state with locking, multi-environment foundation.

---

### Phase 2 — Networking Module (VPC)
**Goal:** Production-grade VPC with 3-tier subnet architecture across 3 AZs.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 4 | `feat/networking-module` | `feat: add VPC module with 3-tier subnets across 3 AZs` | VPC, public/private/isolated subnets, NAT Gateway, IGW, route tables |
| 5 | `feat/security-groups` | `feat: add security groups for EKS, RDS, Redis, ALB` | security-groups.tf with least-privilege rules, referenced by other modules |

**Proves:** Network segmentation, multi-AZ HA, defense-in-depth security groups.

---

### Phase 3 — EKS Cluster Module
**Goal:** Managed Kubernetes cluster with OIDC, addons, and node groups.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 6 | `feat/eks-module` | `feat: add EKS cluster with managed node groups` | EKS cluster, managed node group (t3.medium), cluster role, node role |
| 7 | `feat/eks-addons` | `feat: add EKS addons and OIDC provider` | CoreDNS, kube-proxy, vpc-cni, ebs-csi-driver, OIDC identity provider |
| 8 | `feat/iam-irsa` | `feat: add IAM roles for service accounts (IRSA)` | OIDC-based IAM roles for cluster-autoscaler, external-secrets, ALB controller |

**Proves:** EKS best practices, IRSA for zero-trust pod identity, managed addons.

---

### Phase 4 — Data Layer (RDS + ElastiCache + S3)
**Goal:** Managed database, caching, and storage infrastructure.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 9 | `feat/rds-module` | `feat: add RDS PostgreSQL with multi-AZ and encryption` | RDS instance, subnet group, parameter group, automated backups, encryption at rest |
| 10 | `feat/elasticache-module` | `feat: add ElastiCache Redis cluster` | Redis cluster, subnet group, encryption in transit |
| 11 | `feat/s3-module` | `feat: add S3 buckets with lifecycle policies and encryption` | App assets bucket, versioning, lifecycle rules, SSE-S3 encryption |
| 12 | `feat/ecr-module` | `feat: add ECR repositories with image scanning` | ECR repos for sample-app, lifecycle policy (keep last 10 images), scan on push |

**Proves:** Managed data services, encryption at rest and in transit, backup strategy, cost-aware lifecycle policies.

---

### Phase 5 — Monitoring & Alerting (AWS Layer)
**Goal:** CloudWatch log groups, SNS alerting, infrastructure-level alarms.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 13 | `feat/monitoring-module` | `feat: add CloudWatch log groups and SNS alerting` | EKS control plane logs, RDS logs, SNS topic for alerts |
| 14 | `feat/cloudwatch-alarms` | `feat: add CloudWatch alarms for RDS, EKS, and ALB` | CPU, memory, RDS connections, unhealthy ALB targets, disk pressure |

**Proves:** Infrastructure-level monitoring, proactive alerting, cost-aware CloudWatch usage.

---

### Phase 6 — Multi-Environment Configuration
**Goal:** Environment-specific Terraform variables, root module orchestration.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 15 | `feat/env-configuration` | `feat: add environment-specific tfvars for dev, staging, prod` | dev.tfvars, staging.tfvars, prod.tfvars with different instance sizes, replica counts |
| 16 | `feat/root-module` | `feat: add root module orchestrating all infrastructure modules` | main.tf composing all modules, variables.tf, outputs.tf, locals.tf with common tags |

**Proves:** Environment parity, infrastructure scaling per environment, clean module composition.

---

### Phase 7 — Sample Application & Docker
**Goal:** Build a sample Express app to deploy through the infrastructure.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 17 | `feat/sample-app` | `feat: add sample Express app with health and metrics endpoints` | Express + TypeScript app with /health, /ready, /info, /metrics endpoints |
| 18 | `feat/docker-build` | `feat: add multi-stage Dockerfile and local docker-compose` | Dockerfile (build + runtime stages), .dockerignore, docker-compose.local.yaml |

**Proves:** Container best practices (multi-stage, non-root user, minimal image), local dev workflow.

---

### Phase 8 — Kubernetes Base Configuration
**Goal:** Namespace strategy, RBAC, resource quotas, network policies.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 19 | `feat/k8s-namespaces` | `feat: add namespace definitions and resource quotas` | Namespaces (app, monitoring, argocd, ingress), ResourceQuotas, LimitRanges |
| 20 | `feat/k8s-rbac` | `feat: add RBAC roles and network policies` | ClusterRoles, RoleBindings, namespace-level network isolation |

**Proves:** K8s multi-tenancy, least-privilege RBAC, network segmentation at pod level.

---

### Phase 9 — Kubernetes Application Manifests
**Goal:** Deploy sample app with production-grade K8s patterns.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 21 | `feat/k8s-app-manifests` | `feat: add sample app deployment, service, ingress, and HPA` | Deployment (rolling update, probes, resource limits), Service, Ingress, HPA, PDB |
| 22 | `feat/k8s-secrets` | `feat: add ExternalSecret integration with AWS Secrets Manager` | ExternalSecret CRD, ServiceAccount with IRSA annotation |

**Proves:** Production deployment patterns, auto-scaling, disruption budgets, zero-trust secrets.

---

### Phase 10 — Helm Chart
**Goal:** Templatize the sample app for reusable, environment-aware deployments.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 23 | `feat/helm-chart` | `feat: add Helm chart for sample app with environment values` | Chart.yaml, templates, values.yaml, values-dev/staging/prod.yaml |
| 24 | `feat/helm-tests` | `feat: add Helm test template for connection verification` | templates/tests/test-connection.yaml, helm lint/template validation |

**Proves:** Helm best practices, environment-specific overrides, chart testing.

---

### Phase 11 — GitOps with ArgoCD
**Goal:** Continuous deployment via ArgoCD with App of Apps pattern.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 25 | `feat/argocd-setup` | `feat: add ArgoCD installation and configuration` | ArgoCD install manifest, ConfigMap, bootstrap script |
| 26 | `feat/argocd-apps` | `feat: add ArgoCD applications with App of Apps pattern` | Root application, child applications (sample-app, monitoring, ingress, external-secrets) |

**Proves:** GitOps workflow, declarative deployments, automatic sync, App of Apps pattern.

---

### Phase 12 — Monitoring Stack (Kubernetes Layer)
**Goal:** Prometheus + Grafana on K8s with custom dashboards and alert rules.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 27 | `feat/prometheus-grafana` | `feat: add kube-prometheus-stack Helm values with custom config` | Prometheus scrape config, Grafana data sources, retention, storage |
| 28 | `feat/grafana-dashboards` | `feat: add Grafana dashboards for cluster, app, nodes, and cost` | 4 JSON dashboards provisioned via ConfigMaps |
| 29 | `feat/alert-rules` | `feat: add PrometheusRule alert definitions` | Pod alerts, node alerts, app SLO alerts, infra alerts (4 files) |

**Proves:** Observability stack, custom dashboards, SLO-based alerting, cost awareness.

---

### Phase 13 — CI/CD Pipelines (GitHub Actions)
**Goal:** Automated Terraform, Docker, and Helm workflows.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 30 | `feat/ci-terraform` | `feat: add Terraform plan and apply GitHub Actions workflows` | PR → plan + tfsec + infracost comment, merge → apply |
| 31 | `feat/ci-docker` | `feat: add Docker build, Trivy scan, and ECR push workflow` | Build, vulnerability scan, push to ECR on tag |
| 32 | `feat/ci-helm` | `feat: add Helm lint and template validation workflow` | Helm lint, template render, chart testing |
| 33 | `feat/ci-destroy` | `feat: add manual Terraform destroy workflow` | Manual trigger workflow for teardown (with confirmation) |

**Proves:** Full CI/CD automation, security scanning (tfsec, trivy), cost estimation (infracost), safe destroy.

---

### Phase 14 — Documentation & Runbooks
**Goal:** Production-quality documentation.

| # | Branch | Commits | Description |
|---|--------|---------|-------------|
| 34 | `docs/architecture` | `docs: add architecture decision records` | 5 ADRs explaining key technology choices |
| 35 | `docs/runbooks` | `docs: add operational runbooks` | 5 runbooks (deploy, rollback, scale, DR, secrets rotation) |
| 36 | `docs/readme` | `docs: add comprehensive README with architecture diagrams` | Full README with badges, TOC, Mermaid diagrams, quick start, tech stack table, env vars |
| 37 | `feat/cleanup-scripts` | `feat: add port-forward, bootstrap, and cleanup scripts` | Convenience scripts for common operations |

**Proves:** Documentation maturity, operational readiness, ADR practice.

---

### Release
| # | Branch | Type | Description |
|---|--------|------|-------------|
| 38 | `dev → main` | release | Merge dev into main, tag v1.0.0 |

---

## Key Design Decisions

| Decision | Choice | Reasoning |
|----------|--------|-----------|
| Cloud provider | AWS | Most demanded in job market, largest service catalog |
| IaC tool | Terraform | Multi-cloud capable, HCL is industry standard, massive community |
| State management | S3 + DynamoDB | Native AWS, state locking prevents concurrent corruption |
| Environment strategy | Directory-based tfvars | Clearer than workspaces for multi-env, each env explicit |
| Kubernetes | EKS (managed) | Reduces ops burden, AWS-native IAM integration |
| Pod identity | IRSA (OIDC) | Zero-trust, no static credentials on pods |
| GitOps | ArgoCD | CNCF graduated, better UI than Flux, App of Apps pattern |
| Secrets | External Secrets + AWS Secrets Manager | Better than Sealed Secrets — auto-rotation, centralized |
| Monitoring | kube-prometheus-stack | All-in-one Prometheus + Grafana + AlertManager |
| Ingress | NGINX Ingress Controller | Battle-tested, rich annotation support |
| Container registry | ECR | AWS-native, integrated IAM auth, scan on push |
| Cost awareness | Infracost in CI | PR comments show cost impact before merge |
| Security scanning | tfsec + Trivy | IaC security + container vulnerability scanning |

---

## Environment Sizing

| Resource | Dev | Staging | Prod |
|----------|-----|---------|------|
| EKS node group | 2x t3.medium | 2x t3.large | 3x t3.xlarge |
| RDS instance | db.t3.micro | db.t3.small | db.r6g.large |
| RDS multi-AZ | No | No | Yes |
| ElastiCache | cache.t3.micro | cache.t3.small | cache.r6g.large |
| NAT Gateway | 1 | 1 | 3 (per AZ) |
| App replicas | 1-2 | 2-3 | 2-10 (HPA) |

---

## PR Summary

- **Total feat PRs:** 33
- **Total docs PRs:** 3
- **Total release PRs:** 1 (dev → main)
- **Grand total: 37 PRs + release merge**
- All PRs merge into `dev` first
- Final PR merges `dev → main` for release tag v1.0.0

---

## Verification

1. **Terraform:** `terraform init`, `terraform validate`, `terraform plan -var-file=environments/dev.tfvars` — no errors
2. **tfsec:** `tfsec terraform/` — no critical findings
3. **Helm:** `helm lint helm/sample-app/`, `helm template helm/sample-app/` — valid output
4. **Docker:** `docker build -t sample-app docker/sample-app/` — builds successfully
5. **GitHub Actions:** Push to feature branch → workflows trigger on PR
6. **Local dev:** `docker-compose -f docker/docker-compose.local.yaml up` — app runs with PostgreSQL + Redis
7. **Full deploy (optional):** Run `terraform apply` → `bootstrap-argocd.sh` → ArgoCD deploys everything
