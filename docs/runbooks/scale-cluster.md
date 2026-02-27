# Runbook: Scale Cluster

## Application Scaling (HPA)

### Check current HPA status
```bash
kubectl get hpa -n app
```

### Manual override
```bash
# Scale deployment directly (HPA will resume control after)
kubectl scale deployment/sample-app -n app --replicas=5
```

### Adjust HPA limits
Edit `helm/sample-app/values-prod.yaml`:
```yaml
autoscaling:
  minReplicas: 3
  maxReplicas: 15
  targetCPUUtilizationPercentage: 60
```
Commit and push — ArgoCD will sync.

## Node Scaling

### Check current nodes
```bash
kubectl get nodes
kubectl describe nodes
```

### Manual node scaling (Terraform)
Edit `terraform/environments/prod.tfvars`:
```hcl
eks_node_desired_size = 5
eks_node_max_size     = 15
```

```bash
make plan ENV=prod
make apply ENV=prod
```

### Cluster Autoscaler (Automatic)
The cluster autoscaler automatically adjusts node count when:
- Pods are pending due to insufficient resources
- Nodes are underutilized for 10+ minutes

Check autoscaler logs:
```bash
kubectl logs -f deployment/cluster-autoscaler -n kube-system
```

## Verification
```bash
kubectl get nodes
kubectl get pods -n app -o wide
kubectl top nodes
kubectl top pods -n app
```
