# ADR 003: ArgoCD over Flux

## Status
Accepted

## Context
We need a GitOps controller to automatically sync Kubernetes manifests from Git to the cluster.

## Decision
We chose **ArgoCD** for GitOps continuous deployment.

## Reasoning
- CNCF graduated project with strong community
- Built-in web UI for visualizing application state and sync status
- App of Apps pattern enables managing multiple applications declaratively
- Better multi-tenancy support with projects and RBAC
- Supports Helm charts, Kustomize, and plain YAML out of the box
- More intuitive for teams new to GitOps

## Consequences
- Heavier resource footprint than Flux (multiple components: server, repo-server, controller)
- Requires its own namespace and RBAC configuration
- UI can become a security surface if not properly locked down
