# ADR 001: AWS over GCP

## Status
Accepted

## Context
We need to choose a cloud provider for the infrastructure. Both AWS and GCP are viable options with managed Kubernetes services.

## Decision
We chose **AWS** as the cloud provider.

## Reasoning
- AWS has the largest market share and most job postings require AWS experience
- EKS integrates natively with IAM via IRSA (OIDC-based pod identity)
- Broader service catalog (ECR, Secrets Manager, ElastiCache, RDS, CloudWatch)
- More mature Terraform provider with larger community
- Better enterprise adoption and documentation

## Consequences
- Locked into AWS-specific services (ECR, Secrets Manager, ElastiCache)
- Terraform modules are AWS-specific but the patterns are transferable
- Cost optimization requires AWS-specific knowledge (Reserved Instances, Savings Plans)
