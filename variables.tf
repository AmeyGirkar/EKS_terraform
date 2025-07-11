variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
  default     = "my-eks-cluster"
}

variable "cluster_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
  default     = "1.31"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "node_groups" {
  description = "EKS node groups configuration"
  type = map(object({
    instance_types = list(string)
    scaling_config = object({
      desired_size = number
      max_size     = number
      min_size     = number
    })
    disk_size = number
  }))
  default = {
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
}

variable "tags" {
  description = "A map of tags to add to all resources"
  type        = map(string)
  default = {
    Environment = "dev"
    Project     = "eks-cluster"
  }
}

# Helm Chart Configuration Variables
variable "enable_cert_manager" {
  description = "Enable cert-manager installation"
  type        = bool
  default     = true
}

variable "enable_external_dns" {
  description = "Enable external-dns installation"
  type        = bool
  default     = true
}

variable "enable_secrets_store_csi" {
  description = "Enable secrets-store-csi-driver installation"
  type        = bool
  default     = true
}

variable "enable_nginx_ingress" {
  description = "Enable nginx ingress controller installation"
  type        = bool
  default     = true
}

variable "enable_argocd" {
  description = "Enable ArgoCD installation"
  type        = bool
  default     = true
}

variable "external_dns_domain_filters" {
  description = "Domain filters for external-dns"
  type        = list(string)
  default     = ["example.com"]
}

variable "nginx_ingress_type" {
  description = "Type of nginx ingress (LoadBalancer, NodePort, etc.)"
  type        = string
  default     = "LoadBalancer"
}

variable "argocd_server_ingress_enabled" {
  description = "Enable ingress for ArgoCD server"
  type        = bool
  default     = true
}

variable "argocd_server_ingress_host" {
  description = "Hostname for ArgoCD server ingress"
  type        = string
  default     = "argocd.example.com"
}

variable "argocd_admin_password" {
  description = "Initial admin password for ArgoCD (leave empty for auto-generated)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "argocd_server_extra_args" {
  description = "Extra arguments for ArgoCD server"
  type        = list(string)
  default     = ["--insecure"]
}

# EKS Addons Configuration
variable "cluster_addons" {
  description = "Map of cluster addon configurations to enable for the cluster. Addon name can be the map keys or set with `name`"
  type = map(object({
    addon_version               = optional(string)
    resolve_conflicts_on_create = optional(string, "OVERWRITE")
    resolve_conflicts_on_update = optional(string, "OVERWRITE")
    service_account_role_arn    = optional(string)
  }))
  default = {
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
} 