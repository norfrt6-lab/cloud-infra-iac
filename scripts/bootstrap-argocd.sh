#!/usr/bin/env bash
set -euo pipefail

# Bootstrap ArgoCD on EKS cluster

ARGOCD_VERSION="v2.10.0"

echo "==> Creating argocd namespace..."
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

echo "==> Installing ArgoCD ${ARGOCD_VERSION}..."
kubectl apply -n argocd -f "https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

echo "==> Waiting for ArgoCD to be ready..."
kubectl wait --for=condition=available deployment/argocd-server -n argocd --timeout=300s

echo "==> Applying ArgoCD ConfigMap..."
kubectl apply -f kubernetes/argocd/argocd-cm.yaml

echo "==> Deploying App of Apps..."
kubectl apply -f kubernetes/argocd/app-of-apps.yaml

echo ""
echo "==> ArgoCD is bootstrapped!"
echo ""
echo "Access the UI:"
echo "  kubectl port-forward svc/argocd-server 8443:443 -n argocd"
echo "  Open: https://localhost:8443"
echo ""
echo "Initial admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo ""
