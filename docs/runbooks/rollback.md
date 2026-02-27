# Runbook: Rollback

## Option 1: ArgoCD Rollback (Recommended)

### Via ArgoCD UI
1. Open ArgoCD UI: `https://argocd.example.com`
2. Navigate to the `sample-app` application
3. Click **History and Rollback**
4. Select the previous healthy revision
5. Click **Rollback**

### Via CLI
```bash
# List application history
argocd app history sample-app

# Rollback to previous revision
argocd app rollback sample-app <REVISION_NUMBER>
```

## Option 2: Git Revert
```bash
# Revert the commit that updated the image tag
git revert HEAD
git push origin main
# ArgoCD will auto-sync to the reverted state
```

## Option 3: Kubernetes Rollback
```bash
# View rollout history
kubectl rollout history deployment/sample-app -n app

# Rollback to previous revision
kubectl rollout undo deployment/sample-app -n app

# Rollback to specific revision
kubectl rollout undo deployment/sample-app -n app --to-revision=2
```

## Verification
```bash
kubectl get pods -n app
kubectl rollout status deployment/sample-app -n app
curl https://app.example.com/health
```
