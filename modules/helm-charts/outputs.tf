output "helm_releases" {
  description = "Information about installed Helm releases"
  value = {
    cert_manager = var.enable_cert_manager ? {
      name      = helm_release.cert_manager[0].name
      namespace = helm_release.cert_manager[0].namespace
      version   = helm_release.cert_manager[0].version
      status    = helm_release.cert_manager[0].status
    } : null

    external_dns = var.enable_external_dns ? {
      name      = helm_release.external_dns[0].name
      namespace = helm_release.external_dns[0].namespace
      version   = helm_release.external_dns[0].version
      status    = helm_release.external_dns[0].status
    } : null

    nginx_ingress = var.enable_nginx_ingress ? {
      name      = helm_release.nginx_ingress[0].name
      namespace = helm_release.nginx_ingress[0].namespace
      version   = helm_release.nginx_ingress[0].version
      status    = helm_release.nginx_ingress[0].status
    } : null

    aws_load_balancer_controller = var.enable_nginx_ingress ? {
      name      = helm_release.aws_load_balancer_controller[0].name
      namespace = helm_release.aws_load_balancer_controller[0].namespace
      version   = helm_release.aws_load_balancer_controller[0].version
      status    = helm_release.aws_load_balancer_controller[0].status
    } : null

    secrets_store_csi_driver = var.enable_secrets_store_csi ? {
      name      = helm_release.secrets_store_csi_driver[0].name
      namespace = helm_release.secrets_store_csi_driver[0].namespace
      version   = helm_release.secrets_store_csi_driver[0].version
      status    = helm_release.secrets_store_csi_driver[0].status
    } : null

    secrets_store_csi_driver_provider_aws = var.enable_secrets_store_csi ? {
      name      = helm_release.secrets_store_csi_driver_provider_aws[0].name
      namespace = helm_release.secrets_store_csi_driver_provider_aws[0].namespace
      version   = helm_release.secrets_store_csi_driver_provider_aws[0].version
      status    = helm_release.secrets_store_csi_driver_provider_aws[0].status
    } : null

    argocd = var.enable_argocd ? {
      name      = helm_release.argocd[0].name
      namespace = helm_release.argocd[0].namespace
      version   = helm_release.argocd[0].version
      status    = helm_release.argocd[0].status
    } : null
  }
}

output "external_dns_role_arn" {
  description = "ARN of the IAM role for External DNS"
  value       = var.enable_external_dns ? aws_iam_role.external_dns[0].arn : null
}

output "aws_load_balancer_controller_role_arn" {
  description = "ARN of the IAM role for AWS Load Balancer Controller"
  value       = var.enable_nginx_ingress ? aws_iam_role.aws_load_balancer_controller[0].arn : null
}

output "secrets_store_csi_role_arn" {
  description = "ARN of the IAM role for Secrets Store CSI Driver"
  value       = var.enable_secrets_store_csi ? aws_iam_role.secrets_store_csi[0].arn : null
} 