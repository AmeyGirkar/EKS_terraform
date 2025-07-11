terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.12"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.4"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Data source for EKS cluster
data "aws_eks_cluster" "cluster" {
  name = module.eks.cluster_name
}

data "aws_eks_cluster_auth" "cluster" {
  name = module.eks.cluster_name
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.cluster.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.cluster.token
}

provider "helm" {
  kubernetes {
    host                   = data.aws_eks_cluster.cluster.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.cluster.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.cluster.token
  }
}

# VPC Module
module "vpc" {
  source = "./modules/vpc"
  
  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr
  
  tags = var.tags
}

# EKS Module
module "eks" {
  source = "./modules/eks"
  
  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version
  
  vpc_id          = module.vpc.vpc_id
  subnet_ids      = module.vpc.private_subnet_ids
  
  node_groups     = var.node_groups
  cluster_addons  = var.cluster_addons
  
  tags = var.tags
}

# Helm Charts Module
module "helm_charts" {
  source = "./modules/helm-charts"
  
  cluster_name                = module.eks.cluster_name
  cluster_endpoint           = module.eks.cluster_endpoint
  cluster_certificate_authority = module.eks.cluster_certificate_authority
  cluster_oidc_issuer_url    = module.eks.cluster_oidc_issuer_url
  oidc_provider_arn          = module.eks.oidc_provider_arn
  
  # Chart configurations
  enable_cert_manager         = var.enable_cert_manager
  enable_external_dns         = var.enable_external_dns
  enable_secrets_store_csi    = var.enable_secrets_store_csi
  enable_nginx_ingress        = var.enable_nginx_ingress
  enable_argocd               = var.enable_argocd
  
  # External DNS configuration
  external_dns_domain_filters = var.external_dns_domain_filters
  
  # Nginx Ingress configuration
  nginx_ingress_type = var.nginx_ingress_type
  
  # ArgoCD configuration
  argocd_server_ingress_enabled = var.argocd_server_ingress_enabled
  argocd_server_ingress_host    = var.argocd_server_ingress_host
  argocd_admin_password         = var.argocd_admin_password
  argocd_server_extra_args      = var.argocd_server_extra_args
  
  depends_on = [module.eks]
} 