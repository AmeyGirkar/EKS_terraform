# EKS Cluster Management Makefile
.PHONY: help init plan apply destroy fmt validate check-deps kubeconfig argocd-password port-forward-argocd clean

# Variables
CLUSTER_NAME ?= my-eks-cluster
AWS_REGION ?= us-west-2

# Colors for output
RED := \033[31m
GREEN := \033[32m
YELLOW := \033[33m
BLUE := \033[34m
RESET := \033[0m

help: ## Show this help message
	@echo "$(BLUE)EKS Cluster Management Commands$(RESET)"
	@echo "================================"
	@awk 'BEGIN {FS = ":.*##"} /^[a-zA-Z_-]+:.*?##/ { printf "$(GREEN)%-20s$(RESET) %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

check-deps: ## Check if required tools are installed
	@echo "$(BLUE)Checking dependencies...$(RESET)"
	@command -v terraform >/dev/null 2>&1 || { echo "$(RED)terraform is required but not installed$(RESET)"; exit 1; }
	@command -v aws >/dev/null 2>&1 || { echo "$(RED)aws CLI is required but not installed$(RESET)"; exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { echo "$(RED)kubectl is required but not installed$(RESET)"; exit 1; }
	@echo "$(GREEN)All dependencies are installed$(RESET)"

init: check-deps ## Initialize Terraform
	@echo "$(BLUE)Initializing Terraform...$(RESET)"
	terraform init

validate: ## Validate Terraform configuration
	@echo "$(BLUE)Validating Terraform configuration...$(RESET)"
	terraform validate

fmt: ## Format Terraform files
	@echo "$(BLUE)Formatting Terraform files...$(RESET)"
	terraform fmt -recursive .

plan: ## Show Terraform execution plan
	@echo "$(BLUE)Creating Terraform plan...$(RESET)"
	terraform plan

apply: ## Apply Terraform configuration
	@echo "$(BLUE)Applying Terraform configuration...$(RESET)"
	terraform apply

apply-auto: ## Apply Terraform configuration without confirmation
	@echo "$(BLUE)Applying Terraform configuration (auto-approve)...$(RESET)"
	terraform apply -auto-approve

destroy: ## Destroy all resources
	@echo "$(YELLOW)Destroying all resources...$(RESET)"
	@echo "$(RED)WARNING: This will destroy ALL resources!$(RESET)"
	terraform destroy

destroy-auto: ## Destroy all resources without confirmation
	@echo "$(RED)Destroying all resources (auto-approve)...$(RESET)"
	terraform destroy -auto-approve

kubeconfig: ## Update kubectl configuration for the cluster
	@echo "$(BLUE)Updating kubeconfig...$(RESET)"
	aws eks update-kubeconfig --region $(AWS_REGION) --name $(CLUSTER_NAME)
	@echo "$(GREEN)Kubeconfig updated successfully$(RESET)"

status: ## Check cluster status
	@echo "$(BLUE)Checking cluster status...$(RESET)"
	@kubectl get nodes 2>/dev/null || echo "$(RED)Cannot connect to cluster. Run 'make kubeconfig' first$(RESET)"
	@echo ""
	@echo "$(BLUE)Checking pods in all namespaces...$(RESET)"
	@kubectl get pods --all-namespaces 2>/dev/null || echo "$(RED)Cannot get pods$(RESET)"

argocd-password: ## Get ArgoCD admin password
	@echo "$(BLUE)Getting ArgoCD admin password...$(RESET)"
	@kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" 2>/dev/null | base64 -d || echo "$(RED)Cannot get ArgoCD password. Cluster may not be ready$(RESET)"
	@echo ""

port-forward-argocd: ## Port forward to ArgoCD server
	@echo "$(BLUE)Starting port forward to ArgoCD...$(RESET)"
	@echo "$(GREEN)ArgoCD will be available at: https://localhost:8080$(RESET)"
	@echo "$(YELLOW)Username: admin$(RESET)"
	@echo "$(YELLOW)Password: Run 'make argocd-password' to get the password$(RESET)"
	kubectl port-forward svc/argocd-server -n argocd 8080:443

helm-status: ## Check status of all Helm releases
	@echo "$(BLUE)Checking Helm releases...$(RESET)"
	@helm list --all-namespaces 2>/dev/null || echo "$(RED)Cannot list Helm releases$(RESET)"

addons-status: ## Check EKS addons status
	@echo "$(BLUE)Checking EKS addons status...$(RESET)"
	@aws eks describe-addon --cluster-name $(CLUSTER_NAME) --addon-name coredns --query 'addon.status' --output text 2>/dev/null || echo "$(RED)Cannot get addon status$(RESET)"
	@aws eks describe-addon --cluster-name $(CLUSTER_NAME) --addon-name kube-proxy --query 'addon.status' --output text 2>/dev/null || echo "$(RED)Cannot get addon status$(RESET)"
	@aws eks describe-addon --cluster-name $(CLUSTER_NAME) --addon-name vpc-cni --query 'addon.status' --output text 2>/dev/null || echo "$(RED)Cannot get addon status$(RESET)"
	@aws eks describe-addon --cluster-name $(CLUSTER_NAME) --addon-name aws-ebs-csi-driver --query 'addon.status' --output text 2>/dev/null || echo "$(RED)Cannot get addon status$(RESET)"

logs-argocd: ## Show ArgoCD server logs
	@echo "$(BLUE)Showing ArgoCD server logs...$(RESET)"
	kubectl logs -n argocd -l app.kubernetes.io/name=argocd-server --tail=50

logs-ingress: ## Show NGINX ingress controller logs
	@echo "$(BLUE)Showing NGINX ingress controller logs...$(RESET)"
	kubectl logs -n ingress-nginx -l app.kubernetes.io/component=controller --tail=50

logs-cert-manager: ## Show cert-manager logs
	@echo "$(BLUE)Showing cert-manager logs...$(RESET)"
	kubectl logs -n cert-manager -l app.kubernetes.io/name=cert-manager --tail=50

clean: ## Clean up Terraform files
	@echo "$(BLUE)Cleaning up Terraform files...$(RESET)"
	rm -rf .terraform .terraform.lock.hcl terraform.tfstate terraform.tfstate.backup

setup: ## Initial setup - copy example config
	@if [ ! -f terraform.tfvars ]; then \
		echo "$(BLUE)Copying terraform.tfvars.example to terraform.tfvars$(RESET)"; \
		cp terraform.tfvars.example terraform.tfvars; \
		echo "$(YELLOW)Please edit terraform.tfvars with your values$(RESET)"; \
	else \
		echo "$(GREEN)terraform.tfvars already exists$(RESET)"; \
	fi

# Quick deployment workflow
quick-deploy: setup init apply kubeconfig ## Quick deployment workflow
	@echo "$(GREEN)Deployment complete!$(RESET)"
	@echo "$(BLUE)Next steps:$(RESET)"
	@echo "1. Run 'make argocd-password' to get ArgoCD admin password"
	@echo "2. Run 'make port-forward-argocd' to access ArgoCD UI"
	@echo "3. Access ArgoCD at https://localhost:8080"

# Full deployment with validation
deploy: check-deps setup init validate plan apply kubeconfig status ## Full deployment with validation
	@echo "$(GREEN)Deployment complete with validation!$(RESET)"

# Show cluster info
info: ## Show cluster and ArgoCD information
	@echo "$(BLUE)Cluster Information$(RESET)"
	@echo "==================="
	@echo "$(YELLOW)Cluster Name:$(RESET) $(CLUSTER_NAME)"
	@echo "$(YELLOW)AWS Region:$(RESET) $(AWS_REGION)"
	@echo ""
	@make status
	@echo ""
	@echo "$(BLUE)ArgoCD Access$(RESET)"
	@echo "=============="
	@echo "$(YELLOW)Username:$(RESET) admin"
	@echo "$(YELLOW)Password:$(RESET)"
	@make argocd-password
	@echo ""
	@echo "$(YELLOW)Access via port-forward:$(RESET) make port-forward-argocd"
	@echo "$(YELLOW)Then open:$(RESET) https://localhost:8080" 