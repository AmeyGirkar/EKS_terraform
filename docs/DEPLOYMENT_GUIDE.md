# EKS Cluster Deployment Guide

This guide provides step-by-step instructions for deploying a production-ready Amazon EKS cluster using this Terraform repository.

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Initial Setup](#initial-setup)
3. [Configuration](#configuration)
4. [Deployment](#deployment)
5. [Verification](#verification)
6. [Post-Deployment Tasks](#post-deployment-tasks)
7. [Troubleshooting](#troubleshooting)
8. [Cleanup](#cleanup)

## 🛠️ Prerequisites

### Required Tools

Ensure you have the following tools installed:

```bash
# Check if tools are installed
terraform version    # >= 1.0
aws --version        # >= 2.0
kubectl version      # >= 1.28
helm version         # >= 3.0 (optional)
```

### Installation Commands

#### macOS (using Homebrew)
```bash
# Install required tools
brew install terraform awscli kubectl helm

# Verify installations
terraform version
aws --version
kubectl version --client
helm version
```

#### Linux (Ubuntu/Debian)
```bash
# Install Terraform
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Helm
curl https://baltocdn.com/helm/signing.asc | gpg --dearmor | sudo tee /usr/share/keyrings/helm.gpg > /dev/null
echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/helm.gpg] https://baltocdn.com/helm/stable/debian/ all main" | sudo tee /etc/apt/sources.list.d/helm-stable-debian.list
sudo apt-get update
sudo apt-get install helm
```

### AWS Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured with credentials
3. **Domain** (optional, for ingress configuration)
4. **Route53 Hosted Zone** (optional, for external-dns)

### Required AWS Permissions

Your AWS user/role needs the following permissions:
```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "eks:*",
                "ec2:*",
                "iam:*",
                "route53:*",
                "elasticloadbalancing:*",
                "autoscaling:*",
                "logs:*"
            ],
            "Resource": "*"
        }
    ]
}
```

## 🚀 Initial Setup

### 1. Clone the Repository

```bash
git clone <repository-url>
cd eks-terraform-modules
```

### 2. Configure AWS CLI

```bash
# Configure AWS credentials
aws configure

# Verify access
aws sts get-caller-identity
```

### 3. Set AWS Region (Optional)

```bash
# Set default region
export AWS_DEFAULT_REGION=us-west-2
```

## ⚙️ Configuration

### 1. Create Configuration File

```bash
# Copy example configuration
cp terraform.tfvars.example terraform.tfvars
```

### 2. Edit Configuration

Edit `terraform.tfvars` with your specific values:

```hcl
# AWS Configuration
aws_region = "us-west-2"

# EKS Cluster Configuration
cluster_name    = "my-production-cluster"
cluster_version = "1.31"

# VPC Configuration
vpc_cidr = "10.0.0.0/16"

# Node Groups Configuration
node_groups = {
  main = {
    instance_types = ["t3.medium"]
    scaling_config = {
      desired_size = 2
      max_size     = 4
      min_size     = 1
    }
    disk_size = 20
  }
}

# Helm Chart Configuration
enable_cert_manager      = true
enable_external_dns      = true
enable_secrets_store_csi = true
enable_nginx_ingress     = true
enable_argocd            = true

# External DNS Configuration (Update with your domain)
external_dns_domain_filters = ["yourdomain.com"]

# ArgoCD Configuration (Update with your domain)
argocd_server_ingress_enabled = true
argocd_server_ingress_host    = "argocd.yourdomain.com"

# Tags
tags = {
  Environment = "production"
  Project     = "eks-cluster"
  Owner       = "devops-team"
  ManagedBy   = "terraform"
}
```

### 3. Advanced Configuration Options

#### Multiple Node Groups
```hcl
node_groups = {
  main = {
    instance_types = ["t3.medium"]
    scaling_config = {
      desired_size = 2
      max_size     = 4
      min_size     = 1
    }
    disk_size = 20
  }
  spot = {
    instance_types = ["t3.large", "t3.xlarge"]
    scaling_config = {
      desired_size = 1
      max_size     = 3
      min_size     = 0
    }
    disk_size = 30
  }
}
```

#### Custom EKS Addon Versions
```hcl
cluster_addons = {
  coredns = {
    addon_version = "v1.11.1-eksbuild.9"
  }
  kube-proxy = {
    addon_version = "v1.31.0-eksbuild.3"
  }
  vpc-cni = {
    addon_version = "v1.18.1-eksbuild.3"
  }
  aws-ebs-csi-driver = {
    addon_version = "v1.35.0-eksbuild.1"
  }
}
```

## 🚀 Deployment

### 1. Initialize Terraform

```bash
# Initialize Terraform
terraform init

# Expected output:
# Terraform has been successfully initialized!
```

### 2. Plan Deployment

```bash
# Review the deployment plan
terraform plan

# Save plan for review (optional)
terraform plan -out=tfplan
```

### 3. Deploy Infrastructure

```bash
# Deploy the infrastructure
terraform apply

# Or use saved plan
terraform apply tfplan

# Type 'yes' when prompted
```

**Expected deployment time**: 15-20 minutes

### 4. Monitor Deployment

```bash
# In another terminal, monitor AWS resources
watch -n 30 'aws eks describe-cluster --name my-production-cluster --query "cluster.status"'
```

## ✅ Verification

### 1. Configure kubectl

```bash
# Update kubeconfig
aws eks update-kubeconfig --region us-west-2 --name my-production-cluster

# Verify cluster access
kubectl get nodes
```

### 2. Verify EKS Addons

```bash
# Check addon status
aws eks describe-addon --cluster-name my-production-cluster --addon-name coredns
aws eks describe-addon --cluster-name my-production-cluster --addon-name kube-proxy
aws eks describe-addon --cluster-name my-production-cluster --addon-name vpc-cni
aws eks describe-addon --cluster-name my-production-cluster --addon-name aws-ebs-csi-driver

# Check pods
kubectl get pods -n kube-system
```

### 3. Verify Helm Releases

```bash
# Check all Helm releases
helm list --all-namespaces

# Check specific namespaces
kubectl get pods -n cert-manager
kubectl get pods -n external-dns
kubectl get pods -n ingress-nginx
kubectl get pods -n argocd
```

### 4. Verify Infrastructure

```bash
# Check cluster info
kubectl cluster-info

# Check nodes
kubectl get nodes -o wide

# Check all pods
kubectl get pods --all-namespaces

# Check services
kubectl get svc --all-namespaces
```

## 🔧 Post-Deployment Tasks

### 1. Configure DNS (If using your domain)

#### Update DNS Records
If using external-dns, it will automatically manage DNS records. Otherwise, manually point your domain to the Load Balancer:

```bash
# Get LoadBalancer DNS name
kubectl get svc -n ingress-nginx nginx-ingress-ingress-nginx-controller

# Create CNAME record: argocd.yourdomain.com -> LoadBalancer DNS
```

### 2. Setup TLS Certificates

#### Create ClusterIssuer for cert-manager
```bash
cat <<EOF | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@yourdomain.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF
```

### 3. Access ArgoCD

#### Get Admin Password
```bash
# Get initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d && echo
```

#### Access Methods
```bash
# Method 1: Via Ingress (if configured)
echo "Access ArgoCD at: https://argocd.yourdomain.com"

# Method 2: Port Forward
kubectl port-forward svc/argocd-server -n argocd 8080:443
echo "Access ArgoCD at: https://localhost:8080"
```

#### Login
- **Username**: `admin`
- **Password**: Use the password from the previous step

### 4. Deploy Your First Application

#### Create Application via ArgoCD UI
1. Login to ArgoCD
2. Click "NEW APP"
3. Fill in application details:
   - Application Name: `sample-app`
   - Project: `default`
   - Repository URL: Your Git repository
   - Path: `k8s/`
   - Cluster: `https://kubernetes.default.svc`
   - Namespace: `default`

#### Or via CLI
```bash
# Install ArgoCD CLI
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd

# Login
argocd login argocd.yourdomain.com

# Create application
argocd app create sample-app \
  --repo https://github.com/your-org/your-app-repo \
  --path k8s \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default
```

### 5. Configure Monitoring (Optional)

#### Install Prometheus and Grafana
```bash
# Add Helm repositories
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

# Install Prometheus
helm install prometheus prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  --create-namespace

# Get Grafana admin password
kubectl get secret --namespace monitoring prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 --decode ; echo
```

## 🐛 Troubleshooting

### Common Issues

#### 1. Terraform Init Fails
```bash
# Clear cache and reinitialize
rm -rf .terraform .terraform.lock.hcl
terraform init
```

#### 2. AWS Permissions Issues
```bash
# Verify AWS credentials
aws sts get-caller-identity

# Check specific permissions
aws eks list-clusters
aws ec2 describe-vpcs
```

#### 3. kubectl Connection Issues
```bash
# Update kubeconfig
aws eks update-kubeconfig --region us-west-2 --name my-production-cluster

# Verify context
kubectl config current-context
kubectl config get-contexts
```

#### 4. Helm Release Failures
```bash
# Check Helm release status
helm list --all-namespaces
helm status <release-name> -n <namespace>

# Debug failed releases
kubectl describe pod <pod-name> -n <namespace>
kubectl logs <pod-name> -n <namespace>
```

#### 5. ArgoCD Access Issues
```bash
# Check ArgoCD pods
kubectl get pods -n argocd

# Check ingress
kubectl get ingress -n argocd

# Check service
kubectl get svc -n argocd
```

### Debug Commands

```bash
# Check cluster status
kubectl get nodes
kubectl get pods --all-namespaces

# Check events
kubectl get events --sort-by='.metadata.creationTimestamp'

# Check logs
kubectl logs -n kube-system -l k8s-app=aws-load-balancer-controller
kubectl logs -n cert-manager -l app.kubernetes.io/name=cert-manager
```

### Resource Limits Issues

If you encounter resource issues:

```bash
# Check node resources
kubectl top nodes
kubectl describe nodes

# Check pod resources
kubectl top pods --all-namespaces

# Scale down if needed
kubectl scale deployment <deployment-name> --replicas=1 -n <namespace>
```

## 🧹 Cleanup

### Partial Cleanup (Remove Applications)
```bash
# Remove Helm releases
helm uninstall argocd -n argocd
helm uninstall nginx-ingress -n ingress-nginx
helm uninstall cert-manager -n cert-manager

# Remove namespaces
kubectl delete namespace argocd ingress-nginx cert-manager external-dns
```

### Complete Cleanup (Destroy Infrastructure)
```bash
# Destroy all infrastructure
terraform destroy

# Type 'yes' when prompted
```

**⚠️ Warning**: This will permanently delete all resources including the EKS cluster, VPC, and all data.

### Manual Cleanup (If Terraform Fails)
```bash
# List EKS clusters
aws eks list-clusters

# Delete cluster
aws eks delete-cluster --name my-production-cluster

# Delete VPC and associated resources via AWS Console
```

## 📞 Support

### Getting Help

1. **Check Logs**: Always start by checking pod logs and events
2. **AWS Documentation**: Refer to [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
3. **Terraform Documentation**: Check [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
4. **Community**: Use [AWS re:Post](https://repost.aws/) for community support

### Useful Resources

- [EKS Best Practices Guide](https://aws.github.io/aws-eks-best-practices/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Helm Documentation](https://helm.sh/docs/)

---

**🎉 Congratulations!** You now have a production-ready EKS cluster with GitOps capabilities! 