# Infrastructure Tests

This directory contains automated tests for the cloud-infra-iac project using **Terratest** (Go) and **OPA/Conftest** (Rego).

## Test Structure

```
tests/
├── README.md
├── terratest/                    # Go-based Terraform module tests
│   ├── go.mod
│   ├── go.sum
│   ├── networking_test.go        # VPC, subnets, NAT, security groups
│   ├── s3_test.go                # S3 buckets, encryption, lifecycle
│   ├── ecr_test.go               # ECR repos, immutable tags, scan-on-push
│   ├── eks_test.go               # EKS cluster, node groups, OIDC, addons
│   ├── rds_test.go               # RDS PostgreSQL, encryption, multi-AZ
│   ├── validation_test.go        # Module structure & file existence
│   └── e2e_eks_test.go           # E2E tests (requires AWS credentials)
└── opa/
    └── policy/
        ├── terraform/            # OPA policies for Terraform plans
        │   ├── encryption.rego   # S3, RDS, ECR encryption required
        │   ├── networking.rego   # VPC DNS, subnet tags, SG rules, no public DB
        │   ├── tagging.rego      # Name tags on all resources
        │   ├── iam.rego          # No wildcard actions/principals, IRSA validation
        │   └── eks.rego          # Cluster logging, audit, OIDC provider
        └── kubernetes/           # OPA policies for K8s manifests
            ├── security.rego     # No root, resource limits, probes, no :latest
            ├── rbac.rego         # No cluster-admin, no wildcard verbs, no secret deletion
            └── networking.rego   # No LoadBalancer type, TLS on Ingress
```

## Running Tests Locally

### Prerequisites

| Tool | Version | Required For |
|------|---------|-------------|
| Go | >= 1.21 | Terratest |
| Terraform | >= 1.7 | Terratest (plan-based tests) |
| Conftest | >= 0.61 | OPA policy checks |

### Quick Start (via Docker — no local installs needed)

```bash
# 1. Run OPA policy checks on Kubernetes manifests
docker run --rm -v $(pwd):/app -w /app \
  openpolicyagent/conftest:v0.61.0 test kubernetes/ \
  --policy tests/opa/policy/kubernetes/ --all-namespaces

# 2. Run Terratest validation tests (no AWS needed)
docker run --rm -v $(pwd):/app -w /app/tests/terratest \
  golang:1.21 go test -v -run "TestTerraformModulesExist|TestEnvironmentFilesExist|TestRootModuleFilesExist" -count=1 ./...

# 3. Run Terratest plan-based tests (no AWS needed, but requires Terraform)
docker run --rm -v $(pwd):/app -w /app/tests/terratest \
  golang:1.21 bash -c "
    apt-get update -qq && apt-get install -y -qq unzip > /dev/null 2>&1 &&
    curl -sL https://releases.hashicorp.com/terraform/1.7.0/terraform_1.7.0_linux_amd64.zip -o tf.zip &&
    unzip -q tf.zip && mv terraform /usr/local/bin/ &&
    go test -v -timeout 30m -count=1 ./...
  "
```

### Using Make

```bash
make test              # Run all tests (Terratest + OPA)
make test-terratest    # Run Terratest only
make test-policy       # Run OPA policy checks only
```

### Running Individual Tests

```bash
# Run only networking tests
cd tests/terratest && go test -v -run TestNetworking -count=1 ./...

# Run only S3 module tests
cd tests/terratest && go test -v -run TestS3 -count=1 ./...

# Run only validation tests (fast, no Terraform needed)
cd tests/terratest && go test -v -run "TestTerraform|TestEnvironment|TestRoot" -count=1 ./...
```

## Test Types

### 1. Plan-Based Tests (Terratest)

These tests run `terraform init` + `terraform plan` on individual modules and validate the planned resource configuration. **No AWS credentials or real resources needed.**

What they validate:
- Correct resource types are created
- Configuration values match expectations (CIDR, encryption, tags)
- Resource counts are correct
- Security settings (public access blocks, encryption enabled)
- Multi-environment variations (single vs multi NAT, multi-AZ RDS)

### 2. E2E Tests (Terratest)

Located in `e2e_eks_test.go`. These actually provision AWS resources and validate them. **Requires AWS credentials and costs real money.**

```bash
# Run e2e tests (skipped by default with -short flag)
cd tests/terratest && go test -v -run TestE2E -timeout 45m -count=1 ./...
```

> **Warning:** E2E tests create real AWS resources (VPC, EKS cluster). They include `terraform destroy` cleanup, but if the test fails mid-run, you may need to manually clean up resources.

### 3. OPA Policy Checks (Conftest)

Declarative policies written in Rego that enforce security and compliance rules.

**Terraform policies** run against `terraform plan -json` output:
- Encryption must be enabled (S3, RDS, ECR)
- No public database access
- No unrestricted SSH/RDP security groups
- No wildcard IAM actions or principals
- EKS must have all log types + OIDC provider
- All resources must have Name tags

**Kubernetes policies** run against YAML manifests:
- Containers must have resource limits and requests
- Containers must have readiness and liveness probes
- No `:latest` image tags
- No `cluster-admin` for non-system accounts
- No secret deletion in RBAC roles
- Services should use ClusterIP (not LoadBalancer)

## Adding New Tests

### Adding a Terratest Module Test

1. Create `tests/terratest/<module>_test.go`
2. Use `terraform.InitAndPlanAndShowWithStruct` for plan-based testing
3. Assert on `plan.ResourcePlannedValuesMap["<resource_address>"]`
4. Run with `go test -v -run TestYourModule -count=1 ./...`

### Adding an OPA Policy

1. Create a `.rego` file in the appropriate directory:
   - Terraform: `tests/opa/policy/terraform/`
   - Kubernetes: `tests/opa/policy/kubernetes/`
2. Use `deny` for hard failures, `warn` for advisory messages
3. Test locally: `conftest test <target> --policy tests/opa/policy/<dir>/`

### OPA Policy Error Handling

- **`deny`** — Causes Conftest to return exit code 1 (CI fails). Use for security requirements that must never be violated.
- **`warn`** — Prints a warning but doesn't fail. Use for best practices that may have legitimate exceptions.
- **`violation`** — Same as deny. Used by some conventions but we prefer `deny` for clarity.

## CI Integration

Tests run automatically on PRs via `.github/workflows/test.yaml`:

| Job | Duration | What it does |
|-----|----------|--------------|
| `terratest` | ~3 min | Runs all plan-based Terratest tests |
| `conftest-terraform` | ~1 min | Runs OPA policies on Terraform plan JSON |
| `conftest-kubernetes` | ~30 sec | Runs OPA policies on K8s manifests + Helm rendered templates |
| `validation-report` | ~5 sec | Summarizes results in PR |
