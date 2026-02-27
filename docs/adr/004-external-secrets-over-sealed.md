# ADR 004: External Secrets over Sealed Secrets

## Status
Accepted

## Context
We need to manage Kubernetes secrets securely. Options include Sealed Secrets (encrypted in git) and External Secrets (synced from a secrets manager).

## Decision
We chose **External Secrets Operator** with **AWS Secrets Manager**.

## Reasoning
- Secrets are managed centrally in AWS Secrets Manager
- Automatic rotation support without redeploying
- IRSA provides secure, credential-free access from pods
- No need to distribute encryption keys for sealing
- Works well with the AWS-native stack (RDS passwords, API keys)
- Better audit trail via CloudTrail

## Consequences
- Runtime dependency on AWS Secrets Manager availability
- Requires IRSA role setup for the External Secrets operator
- Slight latency on initial secret fetch during pod startup
- Cost per secret stored and API calls in Secrets Manager
