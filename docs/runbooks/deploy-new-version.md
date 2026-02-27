# Runbook: Deploy New Version

## Prerequisites
- Docker image built and pushed to ECR
- Helm values updated with new image tag

## Steps

### 1. Build and push Docker image
```bash
git tag v1.x.x
git push origin v1.x.x
# GitHub Actions will build, scan with Trivy, and push to ECR
```

### 2. Update Helm values
```bash
# Edit helm/sample-app/values-prod.yaml
image:
  tag: "v1.x.x"
```

### 3. Commit and push
```bash
git add helm/sample-app/values-prod.yaml
git commit -m "chore: bump sample-app to v1.x.x"
git push origin main
```

### 4. ArgoCD auto-sync
ArgoCD detects the change and automatically syncs the deployment.

### 5. Verify
```bash
kubectl get pods -n app -w
kubectl rollout status deployment/sample-app -n app
curl https://app.example.com/info
```

## Rollback
If the deployment fails, see [Rollback Runbook](./rollback.md).
