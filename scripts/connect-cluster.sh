#!/usr/bin/env bash
set -euo pipefail

# Update kubeconfig to connect to EKS cluster

ENV="${1:-dev}"
REGION="${AWS_REGION:-us-east-1}"
CLUSTER_NAME="cloud-infra-iac-${ENV}-cluster"

echo "==> Updating kubeconfig for cluster: $CLUSTER_NAME"
aws eks update-kubeconfig \
  --name "$CLUSTER_NAME" \
  --region "$REGION" \
  --alias "$CLUSTER_NAME"

echo ""
echo "==> Connected to EKS cluster!"
echo "    Cluster:  $CLUSTER_NAME"
echo "    Region:   $REGION"
echo ""
echo "    Verify:   kubectl get nodes"
echo "    Context:  kubectl config current-context"

kubectl get nodes
