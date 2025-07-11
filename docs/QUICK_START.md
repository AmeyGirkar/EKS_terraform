# Quick Start Guide

This quick start guide will get you up and running with an EKS cluster in under 30 minutes.

## ⚡ Prerequisites

- AWS CLI configured with appropriate permissions
- Terraform >= 1.0
- kubectl
- A domain name (optional, for ingress)

## 🚀 5-Minute Setup

### 1. Clone and Configure

```bash
# Clone repository
git clone <repository-url>
cd eks-terraform-modules

# Copy configuration template
cp terraform.tfvars.example terraform.tfvars
```

### 2. Edit Configuration

Edit `terraform.tfvars` with your values:

```hcl
# Minimal configuration
aws_region                    = "us-west-2"
cluster_name                  = "my-cluster"
external_dns_domain_filters   = ["yourdomain.com"]  # Optional
argocd_server_ingress_host    = "argocd.yourdomain.com"  # Optional
```

### 3. Deploy

```bash
# Initialize and deploy
terraform init
terraform apply -auto-approve
```

**⏱️ Deployment Time**: ~15-20 minutes

### 4. Configure kubectl

```bash
# Update kubeconfig
aws eks update-kubeconfig --region us-west-2 --name my-cluster
```

### 5. Verify

```bash
# Check cluster
kubectl get nodes

# Check all services
kubectl get pods --all-namespaces
```

## 🎯 Access ArgoCD

```bash
# Get admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Access via port-forward
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Open: https://localhost:8080
# Username: admin
# Password: (from above command)
```

## 🧹 Cleanup

```bash
terraform destroy -auto-approve
```

## 📚 Next Steps

- Review [Deployment Guide](DEPLOYMENT_GUIDE.md) for detailed configuration
- Configure [TLS certificates](DEPLOYMENT_GUIDE.md#2-setup-tls-certificates)
- Deploy your [first application](DEPLOYMENT_GUIDE.md#4-deploy-your-first-application)

---

**🎉 You're ready to go!** Your EKS cluster with ArgoCD is now running! 