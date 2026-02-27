# Runbook: Disaster Recovery

## RDS Database Recovery

### Restore from automated backup
```bash
aws rds restore-db-instance-to-point-in-time \
  --source-db-instance-identifier cloud-infra-iac-prod-postgres \
  --target-db-instance-identifier cloud-infra-iac-prod-postgres-restored \
  --restore-time "2024-01-15T10:00:00Z" \
  --region us-east-1
```

### Restore from snapshot
```bash
# List snapshots
aws rds describe-db-snapshots \
  --db-instance-identifier cloud-infra-iac-prod-postgres

# Restore
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier cloud-infra-iac-prod-postgres-restored \
  --db-snapshot-identifier <snapshot-id>
```

### Update application to use restored DB
1. Update Secrets Manager with new endpoint
2. Restart application pods: `kubectl rollout restart deployment/sample-app -n app`

## EKS Cluster Recreation

### Full cluster rebuild
```bash
# Terraform will recreate the cluster
make apply ENV=prod

# Reconnect
make connect ENV=prod

# Bootstrap ArgoCD (auto-deploys all apps)
make argocd-bootstrap
```

### ArgoCD will automatically restore:
- All application deployments
- Monitoring stack
- Ingress controller
- External secrets operator

## S3 Data Recovery

### Restore from versioning
```bash
# List object versions
aws s3api list-object-versions --bucket cloud-infra-iac-prod-assets

# Restore specific version
aws s3api copy-object \
  --bucket cloud-infra-iac-prod-assets \
  --copy-source cloud-infra-iac-prod-assets/<key>?versionId=<version-id> \
  --key <key>
```

## Verification Checklist
- [ ] RDS is accessible and data is intact
- [ ] EKS cluster is healthy (`kubectl get nodes`)
- [ ] All pods are running (`kubectl get pods --all-namespaces`)
- [ ] Application responds (`curl https://app.example.com/health`)
- [ ] Monitoring is active (check Grafana dashboards)
- [ ] ArgoCD shows all apps synced
