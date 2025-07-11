# Architecture Overview

This document describes the architecture and components deployed by this Terraform configuration.

## 🏗️ High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                           AWS VPC                               │
│                                                                 │
│  ┌─────────────────┐              ┌─────────────────┐           │
│  │  Public Subnet  │              │  Public Subnet  │           │
│  │      AZ-a       │              │      AZ-b       │           │
│  │                 │              │                 │           │
│  │  ┌─────────────┐│              │┌─────────────┐  │           │
│  │  │ NAT Gateway ││              ││ NAT Gateway │  │           │
│  │  └─────────────┘│              │└─────────────┘  │           │
│  └─────────────────┘              └─────────────────┘           │
│           │                               │                     │
│  ┌─────────────────┐              ┌─────────────────┐           │
│  │ Private Subnet  │              │ Private Subnet  │           │
│  │      AZ-a       │              │      AZ-b       │           │
│  │                 │              │                 │           │
│  │  ┌─────────────┐│              │┌─────────────┐  │           │
│  │  │ EKS Workers ││              ││ EKS Workers │  │           │
│  │  └─────────────┘│              │└─────────────┘  │           │
│  └─────────────────┘              └─────────────────┘           │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────────┐ │
│  │                    EKS Control Plane                       │ │
│  │                   (AWS Managed)                            │ │
│  └─────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
```

## 📦 Component Details

### Infrastructure Components

#### 1. **VPC Module**
- **Purpose**: Provides network isolation and segmentation
- **Components**:
  - VPC with configurable CIDR block
  - 2 Public subnets (across AZs)
  - 2 Private subnets (across AZs)
  - Internet Gateway
  - 2 NAT Gateways (HA setup)
  - Route tables and associations
- **Security**: Worker nodes in private subnets

#### 2. **EKS Cluster**
- **Purpose**: Managed Kubernetes control plane
- **Components**:
  - EKS Cluster (AWS managed)
  - OIDC Identity Provider
  - Cluster Security Groups
  - CloudWatch Logging enabled
- **Authentication**: OIDC for service account integration

#### 3. **Node Groups**
- **Purpose**: Compute capacity for workloads
- **Features**:
  - Auto Scaling Groups
  - Multiple instance types support
  - Configurable scaling policies
  - Spot instance support
- **Security**: IAM roles with minimal permissions

### EKS Addons

#### 1. **CoreDNS**
- **Purpose**: DNS resolution within the cluster
- **Version**: v1.11.1-eksbuild.9
- **Features**: Cluster DNS service discovery

#### 2. **kube-proxy**
- **Purpose**: Network proxy for Kubernetes services
- **Version**: v1.31.0-eksbuild.3
- **Features**: Service load balancing

#### 3. **VPC CNI**
- **Purpose**: Pod networking using AWS VPC
- **Version**: v1.18.1-eksbuild.3
- **Features**:
  - Native VPC networking
  - Security groups for pods
  - OIDC service account integration

#### 4. **AWS EBS CSI Driver**
- **Purpose**: Persistent volume management
- **Version**: v1.35.0-eksbuild.1
- **Features**:
  - Dynamic volume provisioning
  - Snapshot support
  - OIDC service account integration

### Helm Charts & Applications

#### 1. **cert-manager**
- **Purpose**: TLS certificate management
- **Namespace**: cert-manager
- **Features**:
  - Automatic certificate provisioning
  - Let's Encrypt integration
  - Certificate rotation

#### 2. **external-dns**
- **Purpose**: Automatic DNS management
- **Namespace**: external-dns
- **Features**:
  - Route53 integration
  - Automatic A/CNAME record creation
  - OIDC service account integration

#### 3. **NGINX Ingress Controller**
- **Purpose**: HTTP/HTTPS traffic routing
- **Namespace**: ingress-nginx
- **Features**:
  - SSL termination
  - Path-based routing
  - AWS Load Balancer integration

#### 4. **AWS Load Balancer Controller**
- **Purpose**: Native AWS load balancer integration
- **Namespace**: kube-system
- **Features**:
  - ALB/NLB provisioning
  - Target group management
  - OIDC service account integration

#### 5. **Secrets Store CSI Driver**
- **Purpose**: Integration with AWS Secrets Manager
- **Namespace**: kube-system
- **Features**:
  - Mount secrets as volumes
  - Automatic secret rotation
  - AWS Secrets Manager/Parameter Store integration

#### 6. **ArgoCD**
- **Purpose**: GitOps continuous delivery
- **Namespace**: argocd
- **Features**:
  - Git-based deployment
  - Application lifecycle management
  - Multi-cluster support
  - Web UI and CLI

## 🔐 Security Architecture

### Network Security
```
Internet Gateway
       │
   ┌───▼───┐
   │  ALB  │ (Public Load Balancer)
   └───┬───┘
       │
   ┌───▼───┐
   │ NGINX │ (Ingress Controller)
   └───┬───┘
       │
   ┌───▼───┐
   │  App  │ (Application Pods)
   └───────┘
```

### IAM Security
- **Cluster Role**: Minimal permissions for EKS operation
- **Node Group Role**: Standard worker node permissions
- **Service Account Roles**: OIDC-based, least privilege
- **Addon Roles**: Specific permissions per addon

### Pod Security
- Resource limits and requests defined
- Security contexts configured
- Network policies (optional)
- Pod Security Standards compliance

## 🌐 Data Flow

### Ingress Traffic Flow
1. **User Request** → Internet Gateway
2. **Internet Gateway** → Public Subnet Load Balancer
3. **Load Balancer** → NGINX Ingress Controller (Private Subnet)
4. **NGINX** → Application Pods (Private Subnet)

### DNS Resolution Flow
1. **External DNS** monitors ingress resources
2. **External DNS** creates Route53 records
3. **User DNS Query** → Route53
4. **Route53** returns Load Balancer IP

### Certificate Management Flow
1. **cert-manager** monitors ingress annotations
2. **cert-manager** requests certificate from Let's Encrypt
3. **Let's Encrypt** validates domain ownership
4. **cert-manager** stores certificate in Kubernetes secret

### GitOps Flow
1. **Developer** pushes code to Git repository
2. **ArgoCD** detects changes in Git
3. **ArgoCD** syncs changes to Kubernetes cluster
4. **ArgoCD** monitors application health

## 📊 Monitoring & Observability

### Built-in Monitoring
- **EKS Control Plane Logs**: CloudWatch integration
- **Node Metrics**: CloudWatch Container Insights (optional)
- **Application Logs**: Configurable logging destinations

### Recommended Additions
- **Prometheus**: Metrics collection
- **Grafana**: Metrics visualization
- **Fluentd/Fluent Bit**: Log aggregation
- **Jaeger**: Distributed tracing

## 🚀 Scaling Architecture

### Horizontal Scaling
- **Cluster Autoscaler**: Automatic node scaling
- **Horizontal Pod Autoscaler**: Pod replica scaling
- **Vertical Pod Autoscaler**: Pod resource scaling

### Multi-Environment Support
```
├── environments/
│   ├── dev/
│   │   └── terraform.tfvars
│   ├── staging/
│   │   └── terraform.tfvars
│   └── prod/
│       └── terraform.tfvars
```

### Multi-Region Deployment
- Deploy same configuration in multiple regions
- Use ArgoCD for cross-region application deployment
- Configure Route53 health checks for failover

## 🔄 Upgrade Strategy

### Kubernetes Version Upgrades
1. Update `cluster_version` in configuration
2. Plan and apply Terraform changes
3. Update node groups
4. Update addons to compatible versions

### Application Upgrades
1. Update application manifests in Git
2. ArgoCD automatically syncs changes
3. Monitor deployment health
4. Rollback if needed via ArgoCD

## 💰 Cost Optimization

### Infrastructure Costs
- **EKS Control Plane**: $0.10/hour per cluster
- **Worker Nodes**: EC2 instance costs
- **NAT Gateways**: $0.045/hour + data transfer
- **Load Balancers**: $0.0225/hour (ALB)

### Cost Reduction Strategies
- Use Spot instances for non-critical workloads
- Right-size node groups
- Enable cluster autoscaler
- Use Fargate for sporadic workloads

## 🛡️ Disaster Recovery

### Backup Strategy
- **etcd**: Automatic EKS backups
- **Persistent Volumes**: EBS snapshots
- **Configuration**: Git repository backup
- **Secrets**: AWS Secrets Manager backup

### Recovery Procedures
1. **Cluster Recreation**: Terraform apply
2. **Application Restoration**: ArgoCD sync from Git
3. **Data Restoration**: EBS snapshot restoration
4. **DNS Updates**: External DNS automatic update

---

This architecture provides a robust, scalable, and secure foundation for running containerized applications on AWS EKS with GitOps practices. 