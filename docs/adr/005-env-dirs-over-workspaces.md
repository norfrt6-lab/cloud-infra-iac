# ADR 005: Environment Directories over Terraform Workspaces

## Status
Accepted

## Context
We need to manage multiple environments (dev, staging, prod) with Terraform. Options include Terraform workspaces and separate variable files per environment.

## Decision
We chose **directory-based tfvars files** (`environments/dev.tfvars`, etc.) over Terraform workspaces.

## Reasoning
- Each environment's configuration is explicit and visible in one file
- Easier to review environment differences in PRs
- No hidden state — `terraform plan -var-file=environments/dev.tfvars` is self-documenting
- Works better with CI/CD pipelines (explicit environment parameter)
- Avoids workspace state confusion where `terraform workspace select` can cause accidental applies

## Consequences
- Slightly more verbose commands (must pass `-var-file` flag)
- State file key should include environment name for isolation
- All environments share the same module code (which is a feature, not a bug)
