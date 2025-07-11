# EKS Cluster with Helm Charts - Terraform Modular Setup

This repository contains a modular Terraform configuration to deploy an Amazon EKS cluster with essential Kubernetes add-ons using Helm charts.

## 🚀 What's Included

- **EKS Cluster**: Production-ready Amazon EKS cluster with OIDC provider
- **VPC Setup**: Custom VPC with public/private subnets across multiple AZs
- **Node Groups**: Managed worker nodes with configurable instance types
- **EKS Addons**: Standard cluster addons with proper IAM roles
  - **CoreDNS**: DNS resolution for the cluster
  - **kube-proxy**: Kubernetes network proxy
  - **VPC CNI**: AWS VPC networking for pods
  - **AWS EBS CSI Driver**: Persistent volume management
- **Helm Charts**:
  - **cert-manager**: TLS certificate management
  - **external-dns**: Automatic DNS management for services
  - **secrets-store-csi-driver**: Integration with AWS Secrets Manager/Parameter Store
  - **nginx-ingress**: Ingress controller for HTTP/HTTPS traffic
  - **argocd**: GitOps continuous delivery tool for Kubernetes

## 📁 Project Structure

```
.
├── main.tf                           # Main Terraform configuration
├── variables.tf                      # Input variables
├── outputs.tf                        # Output values
├── terraform.tfvars.example          # Example configuration
├── README.md                         # This file
└── modules/
    ├── vpc/                          # VPC module
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── eks/                          # EKS cluster module
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── helm-charts/                  # Helm charts module
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

## 🛠️ Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** >= 1.0
3. **kubectl** for cluster management
4. **Helm** for chart management (optional, managed by Terraform)

## 📋 Quick Start

For a rapid deployment, see our [Quick Start Guide](docs/QUICK_START.md).

**5-Minute Setup:**
```bash
# 1. Clone and configure
git clone <repository-url>
cd eks-terraform-modules

# 2. Quick deployment (using Makefile)
make quick-deploy

# That's it! 🎉
```

**Or manually:**
```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
terraform init && terraform apply -auto-approve
aws eks update-kubeconfig --region us-west-2 --name my-cluster
```

## 📖 Documentation

| Document | Description |
|----------|-------------|
| [📚 Deployment Guide](docs/DEPLOYMENT_GUIDE.md) | Complete step-by-step deployment instructions |
| [⚡ Quick Start](docs/QUICK_START.md) | Get up and running in 5 minutes |
| [🏗️ Architecture](docs/ARCHITECTURE.md) | Detailed architecture and component overview |
| [📋 Examples](examples/) | Sample ArgoCD applications and configurations |
| [🔧 Makefile](Makefile) | Automation commands (`make help` for all options) |

## 🛠️ Common Commands

Using the included Makefile for easier management:

```bash
make help           # Show all available commands
make quick-deploy   # Deploy everything with minimal setup
make status         # Check cluster and pod status  
make argocd-password # Get ArgoCD admin password
make port-forward-argocd # Access ArgoCD UI locally
make destroy        # Clean up all resources
```

## ⚙️ Configuration Options

### Core Configuration

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region for deployment | `us-west-2` |
| `cluster_name` | EKS cluster name | `my-eks-cluster` |
| `cluster_version` | Kubernetes version | `1.31` |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` |

### EKS Cluster Addons

Configure standard EKS addons with specific versions:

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

### Helm Charts

| Variable | Description | Default |
|----------|-------------|---------|
| `enable_cert_manager` | Install cert-manager | `true` |
| `enable_external_dns` | Install external-dns | `true` |
| `enable_secrets_store_csi` | Install secrets-store-csi-driver | `true` |
| `enable_nginx_ingress` | Install nginx ingress controller | `true` |
| `enable_argocd` | Install ArgoCD | `true` |

### ArgoCD Configuration

| Variable | Description | Default |
|----------|-------------|---------|
| `argocd_server_ingress_enabled` | Enable ingress for ArgoCD server | `true` |
| `argocd_server_ingress_host` | Hostname for ArgoCD server ingress | `argocd.example.com` |
| `argocd_admin_password` | Initial admin password (leave empty for auto-generated) | `""` |
| `argocd_server_extra_args` | Extra arguments for ArgoCD server | `["--insecure"]` |

### Node Groups

Configure multiple node groups with different instance types:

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

## 🔐 Security Features

- **IAM Roles**: Least-privilege IAM roles for all components
- **OIDC Provider**: Service account token authentication
- **Security Groups**: Properly configured network security
- **Private Subnets**: Worker nodes in private subnets
- **Encryption**: EBS volumes encrypted by default

## 📊 Outputs

After deployment, important information is output:

```bash
terraform output cluster_endpoint
terraform output cluster_name
terraform output cluster_addons
terraform output helm_releases
```

## 🔧 Post-Deployment Steps

### 1. Verify Cluster Status
```bash
kubectl get nodes
kubectl get pods --all-namespaces
```

### 2. Check EKS Addons
```bash
aws eks describe-addon --cluster-name my-production-cluster --addon-name coredns
aws eks describe-addon --cluster-name my-production-cluster --addon-name kube-proxy
aws eks describe-addon --cluster-name my-production-cluster --addon-name vpc-cni
aws eks describe-addon --cluster-name my-production-cluster --addon-name aws-ebs-csi-driver
```

### 3. Check Helm Releases
```bash
helm list --all-namespaces
```

### 4. Configure External DNS (if enabled)
Update Route53 hosted zone with appropriate permissions for external-dns service account.

### 5. Configure Cert-Manager (if enabled)
Create ClusterIssuer for Let's Encrypt or other certificate authorities:

```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
```

### 6. Access ArgoCD (if enabled)

#### Get Initial Admin Password (if not set via variable):
```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
```

#### Access ArgoCD UI:
- **Via Ingress**: `https://argocd.yourdomain.com` (if ingress is enabled)
- **Via Port Forward**: 
  ```bash
  kubectl port-forward svc/argocd-server -n argocd 8080:443
  # Access at https://localhost:8080
  ```

#### Login:
- Username: `admin`
- Password: Use the password from above or your configured password

#### Install ArgoCD CLI (optional):
```bash
# macOS
brew install argocd

# Linux
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
```

#### Login via CLI:
```bash
argocd login argocd.yourdomain.com
# or for port-forward
argocd login localhost:8080
```

### 7. Create Your First ArgoCD Application

#### Via ArgoCD UI:
1. Navigate to Applications
2. Click "NEW APP"
3. Fill in application details:
   - Application Name: `my-app`
   - Project: `default`
   - Sync Policy: `Manual` or `Automatic`
   - Repository URL: `https://github.com/your-org/your-app-repo`
   - Path: `k8s/` (path to your Kubernetes manifests)
   - Cluster: `https://kubernetes.default.svc`
   - Namespace: `default`

#### Via ArgoCD CLI:
```bash
argocd app create my-app \
  --repo https://github.com/your-org/your-app-repo \
  --path k8s \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace default \
  --sync-policy automated \
  --auto-prune \
  --self-heal
```

#### Via GitOps (Recommended):
Create an Application manifest in your Git repository:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: my-app
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/your-org/your-app-repo
    targetRevision: HEAD
    path: k8s
  destination:
    server: https://kubernetes.default.svc
    namespace: default
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
    syncOptions:
    - CreateNamespace=true
```

## 🏗️ Module Details

### VPC Module
- Creates VPC with public and private subnets
- Sets up NAT gateways for private subnet internet access
- Configures route tables and security groups
- Tags subnets for EKS and load balancer discovery

### EKS Module
- Deploys EKS cluster with specified version
- Creates OIDC identity provider
- Sets up node groups with auto-scaling
- Installs and manages standard EKS addons:
  - CoreDNS for DNS resolution
  - kube-proxy for network proxying
  - VPC CNI for pod networking (with IAM role)
  - AWS EBS CSI Driver for persistent volumes (with IAM role)
- Configures cluster logging

### Helm Charts Module
- Installs and configures cert-manager
- Sets up external-dns with Route53 integration
- Deploys secrets-store-csi-driver with AWS provider
- Installs nginx ingress controller with AWS Load Balancer Controller
- Deploys ArgoCD with ingress, RBAC, and resource management

## 🧹 Cleanup

To destroy the infrastructure:

```bash
terraform destroy
```

**Note**: Ensure all LoadBalancers and other AWS resources created by Kubernetes are cleaned up before destroying Terraform resources.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test the deployment
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Troubleshooting

### Common Issues

1. **OIDC Provider Issues**: Ensure IAM roles have correct trust relationships
2. **Node Group Failures**: Check subnet tags and security group configurations
3. **EKS Addon Failures**: Verify addon versions are compatible with cluster version
4. **Helm Installation Failures**: Verify cluster connectivity and RBAC permissions
5. **External DNS Issues**: Check Route53 permissions and domain filters
6. **VPC CNI Issues**: Ensure proper IAM role permissions for pod networking

### Getting Help

- Check AWS EKS documentation
- Review Terraform AWS provider documentation
- Consult individual Helm chart documentation
- Open an issue in this repository

## 📚 Additional Resources

- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Cert-Manager Documentation](https://cert-manager.io/docs/)
- [External DNS Documentation](https://github.com/kubernetes-sigs/external-dns)
- [Secrets Store CSI Driver](https://secrets-store-csi-driver.sigs.k8s.io/)
- [NGINX Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/en/stable/)
- [GitOps with ArgoCD](https://argoproj.github.io/argo-cd/) 