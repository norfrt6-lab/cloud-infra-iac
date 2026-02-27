# ADR 006: Terratest + OPA/Conftest for Infrastructure Testing

## Status

Accepted

## Context

Infrastructure as Code needs automated testing to catch regressions, enforce security policies, and validate architectural decisions before deployment. The project had no automated testing, which is a gap for senior-level infrastructure work.

We needed:
1. **Unit/Integration tests** for Terraform modules — verify resources are created correctly
2. **Policy-as-code** for both Terraform plans and Kubernetes manifests — enforce security and compliance

## Decision

We chose **Terratest** (Go) for Terraform module testing and **OPA/Conftest** for policy enforcement.

### Terratest over alternatives

| Tool | Pros | Cons |
|------|------|------|
| **Terratest** | Real Go tests, plan-based (no AWS needed), rich assertions, industry standard | Requires Go knowledge |
| `terraform test` (native) | Built into Terraform 1.6+ | Limited assertions, no plan-level validation |
| Kitchen-Terraform | Ruby-based, mature | Less common, slower adoption |
| Checkov | Python, policy-focused | Not a testing framework, overlaps with tfsec |

**Terratest wins** because:
- Plan-based testing validates module behavior without provisioning real cloud resources
- Go's type system catches test errors at compile time
- `InitAndPlanAndShowWithStruct` provides structured access to planned resource values
- Industry standard for Terraform testing in production teams

### OPA/Conftest over alternatives

| Tool | Pros | Cons |
|------|------|------|
| **OPA/Conftest** | CNCF standard, works on any structured data (Terraform JSON + K8s YAML), Rego is purpose-built | Rego learning curve |
| Sentinel | HashiCorp native | Enterprise-only, vendor lock-in |
| Kyverno | K8s-native | Only for Kubernetes, not Terraform |
| Checkov | Python policies | Opinionated, less flexible than Rego |

**OPA/Conftest wins** because:
- Single policy language (Rego) for both Terraform and Kubernetes
- CNCF graduated project with strong ecosystem
- Conftest provides CLI for CI/CD integration
- Policies are declarative and auditable

## Consequences

### Positive
- Terraform modules are validated without AWS credentials or real infrastructure
- Security policies (encryption, public access, RBAC) are enforced as code
- Tests run in CI on every PR (~2-3 minutes total)
- Policy violations are caught before merge

### Negative
- Go and Rego are additional languages developers need to understand
- Plan-based tests don't catch runtime issues (e.g., IAM permission errors)
- OPA policies need maintenance as infrastructure evolves

### Testing Strategy

| Layer | Tool | What it tests |
|-------|------|---------------|
| Module structure | Terratest | Files exist, modules have required outputs |
| Resource configuration | Terratest | Correct values in Terraform plan (CIDR, encryption, tags) |
| Security policies | OPA/Conftest | Encryption enabled, no public access, no wildcards |
| Kubernetes manifests | OPA/Conftest | Resource limits, probes, RBAC least-privilege |
| Infrastructure security | tfsec | Static analysis of HCL for misconfigurations |
