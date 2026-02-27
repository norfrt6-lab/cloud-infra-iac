#!/usr/bin/env bash
set -euo pipefail

# Destroy all resources — use with caution!

ENV="${1:-dev}"

echo "========================================="
echo "  WARNING: DESTRUCTIVE OPERATION"
echo "  Environment: ${ENV}"
echo "========================================="
echo ""
read -p "Type 'destroy' to confirm: " CONFIRM

if [ "$CONFIRM" != "destroy" ]; then
  echo "Aborted."
  exit 1
fi

echo ""
echo "==> Removing ArgoCD applications..."
kubectl delete -f kubernetes/argocd/app-of-apps.yaml --ignore-not-found || true

echo "==> Waiting for ArgoCD to clean up..."
sleep 30

echo "==> Destroying Terraform resources..."
cd terraform
terraform init
terraform destroy \
  -var-file="environments/${ENV}.tfvars" \
  -auto-approve

echo ""
echo "==> All resources destroyed for environment: ${ENV}"
