variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  type        = string
}

variable "cluster_certificate_authority" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  type        = string
}

variable "cluster_oidc_issuer_url" {
  description = "The URL on the EKS cluster OIDC Issuer"
  type        = string
}

variable "oidc_provider_arn" {
  description = "The ARN of the OIDC Provider for the EKS cluster"
  type        = string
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

variable "enable_argocd" {
  description = "Enable ArgoCD installation"
  type        = bool
  default     = true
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
  default     = ["--insecure"] # Required for ingress without TLS termination at ArgoCD level
} 