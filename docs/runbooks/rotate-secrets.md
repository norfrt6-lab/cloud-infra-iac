# Runbook: Rotate Secrets

## RDS Password Rotation

### 1. Generate new password in Secrets Manager
```bash
aws secretsmanager rotate-secret \
  --secret-id cloud-infra-iac-prod/rds/password \
  --region us-east-1
```

### 2. Update RDS password
```bash
aws rds modify-db-instance \
  --db-instance-identifier cloud-infra-iac-prod-postgres \
  --master-user-password "$(aws secretsmanager get-secret-value \
    --secret-id cloud-infra-iac-prod/rds/password \
    --query SecretString --output text | jq -r .password)"
```

### 3. Restart application to pick up new secret
External Secrets Operator will sync automatically (refreshInterval: 1h).
For immediate sync:
```bash
# Force refresh
kubectl annotate externalsecret sample-app-secrets -n app \
  force-sync=$(date +%s) --overwrite

# Restart pods
kubectl rollout restart deployment/sample-app -n app
```

## Application API Keys

### 1. Update in Secrets Manager
```bash
aws secretsmanager put-secret-value \
  --secret-id cloud-infra-iac-prod/app/api-keys \
  --secret-string '{"API_KEY":"new-key-value"}'
```

### 2. Wait for External Secrets sync or force refresh
```bash
kubectl annotate externalsecret sample-app-secrets -n app \
  force-sync=$(date +%s) --overwrite
```

## ArgoCD Admin Password
```bash
# Reset ArgoCD admin password
kubectl -n argocd patch secret argocd-secret \
  -p '{"stringData": {
    "admin.password": "'$(htpasswd -nbBC 10 "" "new-password" | tr -d ':\n')'",
    "admin.passwordMtime": "'$(date +%FT%T%Z)'"
  }}'
```

## Verification
```bash
# Test database connection
kubectl exec -it deployment/sample-app -n app -- \
  node -e "require('pg').Pool({connectionString: process.env.DATABASE_URL}).query('SELECT 1')"

# Test application health
curl https://app.example.com/health
```
