.PHONY: help init plan apply destroy fmt validate lint test test-terratest test-policy docker-build docker-run helm-lint helm-template argocd-bootstrap port-forward clean

ENV ?= dev

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# Terraform
init: ## Initialize Terraform
	cd terraform && terraform init

plan: ## Run Terraform plan (ENV=dev|staging|prod)
	cd terraform && terraform plan -var-file=environments/$(ENV).tfvars

apply: ## Run Terraform apply (ENV=dev|staging|prod)
	cd terraform && terraform apply -var-file=environments/$(ENV).tfvars

destroy: ## Run Terraform destroy (ENV=dev|staging|prod)
	cd terraform && terraform destroy -var-file=environments/$(ENV).tfvars

fmt: ## Format Terraform files
	cd terraform && terraform fmt -recursive

validate: ## Validate Terraform configuration
	cd terraform && terraform validate

lint: ## Run tfsec security scan
	tfsec terraform/

# Testing
test: test-terratest test-policy ## Run all tests

test-terratest: ## Run Terratest plan-based tests
	cd tests/terratest && go test -v -timeout 30m -count=1 ./...

test-policy: ## Run OPA/Conftest policy checks
	conftest test kubernetes/**/*.yaml --policy tests/opa/policy/kubernetes/ --all-namespaces
	@echo "---"
	@echo "Kubernetes policy checks passed"

# Docker
docker-build: ## Build sample app Docker image
	docker build -t sample-app docker/sample-app/

docker-run: ## Run local dev environment
	docker compose -f docker/docker-compose.local.yaml up

docker-down: ## Stop local dev environment
	docker compose -f docker/docker-compose.local.yaml down

# Helm
helm-lint: ## Lint Helm chart
	helm lint helm/sample-app/

helm-template: ## Render Helm templates
	helm template sample-app helm/sample-app/ -f helm/sample-app/values-$(ENV).yaml

# ArgoCD
argocd-bootstrap: ## Bootstrap ArgoCD on cluster
	./scripts/bootstrap-argocd.sh

# Utilities
port-forward: ## Port-forward Grafana, ArgoCD, and app
	./scripts/port-forward.sh

connect: ## Update kubeconfig for EKS cluster
	./scripts/connect-cluster.sh $(ENV)

clean: ## Destroy all resources
	./scripts/cleanup.sh
