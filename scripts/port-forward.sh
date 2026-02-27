#!/usr/bin/env bash
set -euo pipefail

# Port-forward Grafana, ArgoCD, and application for local access

echo "==> Starting port-forwards..."
echo ""
echo "Services will be available at:"
echo "  Grafana:   http://localhost:3000"
echo "  ArgoCD:    http://localhost:8443"
echo "  Prometheus: http://localhost:9090"
echo "  App:       http://localhost:8080"
echo ""

# Grafana
kubectl port-forward svc/kube-prometheus-stack-grafana 3000:80 -n monitoring &

# ArgoCD
kubectl port-forward svc/argocd-server 8443:443 -n argocd &

# Prometheus
kubectl port-forward svc/kube-prometheus-stack-prometheus 9090:9090 -n monitoring &

# Sample app
kubectl port-forward svc/sample-app 8080:80 -n app &

echo ""
echo "==> All port-forwards started. Press Ctrl+C to stop."

# ArgoCD initial password
echo ""
echo "ArgoCD admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
echo ""

wait
