# ADR 002: EKS over kops

## Status
Accepted

## Context
We need a Kubernetes cluster on AWS. Options include EKS (managed), kops (self-managed), and kubeadm.

## Decision
We chose **Amazon EKS** (managed Kubernetes).

## Reasoning
- AWS manages the control plane — no patching, scaling, or HA configuration needed
- Native integration with IAM, VPC networking, and CloudWatch
- IRSA (IAM Roles for Service Accounts) for zero-trust pod identity
- Managed node groups handle instance lifecycle and OS patching
- EKS add-ons simplify CoreDNS, kube-proxy, VPC CNI management
- Industry standard for production Kubernetes on AWS

## Consequences
- Higher base cost than self-managed ($0.10/hour per cluster)
- Less control over control plane configuration
- Dependent on AWS EKS release cycle for Kubernetes version upgrades
