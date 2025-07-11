# Cert-Manager
resource "helm_release" "cert_manager" {
  count = var.enable_cert_manager ? 1 : 0

  name       = "cert-manager"
  repository = "https://charts.jetstack.io"
  chart      = "cert-manager"
  version    = "v1.13.2"
  namespace  = "cert-manager"

  create_namespace = true

  set {
    name  = "installCRDs"
    value = "true"
  }

  set {
    name  = "global.leaderElection.namespace"
    value = "cert-manager"
  }
}

# External DNS IAM Role
data "aws_iam_policy_document" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:sub"
      values   = ["system:serviceaccount:external-dns:external-dns"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    principals {
      identifiers = [var.oidc_provider_arn]
      type        = "Federated"
    }
  }
}

resource "aws_iam_role" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  assume_role_policy = data.aws_iam_policy_document.external_dns[0].json
  name               = "${var.cluster_name}-external-dns"
}

resource "aws_iam_policy" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  name        = "${var.cluster_name}-external-dns"
  description = "IAM policy for External DNS"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "route53:ChangeResourceRecordSets"
        ]
        Resource = "arn:aws:route53:::hostedzone/*"
      },
      {
        Effect = "Allow"
        Action = [
          "route53:ListHostedZones",
          "route53:ListResourceRecordSets"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  role       = aws_iam_role.external_dns[0].name
  policy_arn = aws_iam_policy.external_dns[0].arn
}

# External DNS
resource "helm_release" "external_dns" {
  count = var.enable_external_dns ? 1 : 0

  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  chart      = "external-dns"
  version    = "1.13.1"
  namespace  = "external-dns"

  create_namespace = true

  set {
    name  = "provider"
    value = "aws"
  }

  set {
    name  = "aws.region"
    value = data.aws_region.current.name
  }

  set {
    name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
    value = aws_iam_role.external_dns[0].arn
  }

  set {
    name  = "policy"
    value = "sync"
  }

  dynamic "set" {
    for_each = var.external_dns_domain_filters
    content {
      name  = "domainFilters[${set.key}]"
      value = set.value
    }
  }

  depends_on = [aws_iam_role_policy_attachment.external_dns]
}

# AWS Load Balancer Controller IAM Role
data "aws_iam_policy_document" "aws_load_balancer_controller" {
  count = var.enable_nginx_ingress ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:aws-load-balancer-controller"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    principals {
      identifiers = [var.oidc_provider_arn]
      type        = "Federated"
    }
  }
}

resource "aws_iam_role" "aws_load_balancer_controller" {
  count = var.enable_nginx_ingress ? 1 : 0

  assume_role_policy = data.aws_iam_policy_document.aws_load_balancer_controller[0].json
  name               = "${var.cluster_name}-aws-load-balancer-controller"
}

data "http" "aws_load_balancer_controller_policy" {
  count = var.enable_nginx_ingress ? 1 : 0
  url   = "https://raw.githubusercontent.com/kubernetes-sigs/aws-load-balancer-controller/v2.6.0/docs/install/iam_policy.json"
}

resource "aws_iam_policy" "aws_load_balancer_controller" {
  count = var.enable_nginx_ingress ? 1 : 0

  name        = "${var.cluster_name}-aws-load-balancer-controller"
  description = "IAM policy for AWS Load Balancer Controller"
  policy      = data.http.aws_load_balancer_controller_policy[0].response_body
}

resource "aws_iam_role_policy_attachment" "aws_load_balancer_controller" {
  count = var.enable_nginx_ingress ? 1 : 0

  role       = aws_iam_role.aws_load_balancer_controller[0].name
  policy_arn = aws_iam_policy.aws_load_balancer_controller[0].arn
}

# AWS Load Balancer Controller
resource "helm_release" "aws_load_balancer_controller" {
  count = var.enable_nginx_ingress ? 1 : 0

  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = "1.6.2"
  namespace  = "kube-system"

  set {
    name  = "clusterName"
    value = var.cluster_name
  }

  set {
    name  = "serviceAccount.create"
    value = "true"
  }

  set {
    name  = "serviceAccount.name"
    value = "aws-load-balancer-controller"
  }

  set {
    name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
    value = aws_iam_role.aws_load_balancer_controller[0].arn
  }

  depends_on = [aws_iam_role_policy_attachment.aws_load_balancer_controller]
}

# NGINX Ingress Controller
resource "helm_release" "nginx_ingress" {
  count = var.enable_nginx_ingress ? 1 : 0

  name       = "nginx-ingress"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  version    = "4.8.3"
  namespace  = "ingress-nginx"

  create_namespace = true

  set {
    name  = "controller.service.type"
    value = var.nginx_ingress_type
  }

  set {
    name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/aws-load-balancer-type"
    value = "nlb"
  }

  set {
    name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/aws-load-balancer-cross-zone-load-balancing-enabled"
    value = "true"
  }

  depends_on = [helm_release.aws_load_balancer_controller]
}

# Secrets Store CSI Driver IAM Role
data "aws_iam_policy_document" "secrets_store_csi" {
  count = var.enable_secrets_store_csi ? 1 : 0

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    effect  = "Allow"

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:sub"
      values   = ["system:serviceaccount:kube-system:secrets-store-csi-driver"]
    }

    condition {
      test     = "StringEquals"
      variable = "${replace(var.cluster_oidc_issuer_url, "https://", "")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    principals {
      identifiers = [var.oidc_provider_arn]
      type        = "Federated"
    }
  }
}

resource "aws_iam_role" "secrets_store_csi" {
  count = var.enable_secrets_store_csi ? 1 : 0

  assume_role_policy = data.aws_iam_policy_document.secrets_store_csi[0].json
  name               = "${var.cluster_name}-secrets-store-csi-driver"
}

resource "aws_iam_policy" "secrets_store_csi" {
  count = var.enable_secrets_store_csi ? 1 : 0

  name        = "${var.cluster_name}-secrets-store-csi-driver"
  description = "IAM policy for Secrets Store CSI Driver"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret",
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "secrets_store_csi" {
  count = var.enable_secrets_store_csi ? 1 : 0

  role       = aws_iam_role.secrets_store_csi[0].name
  policy_arn = aws_iam_policy.secrets_store_csi[0].arn
}

# Secrets Store CSI Driver
resource "helm_release" "secrets_store_csi_driver" {
  count = var.enable_secrets_store_csi ? 1 : 0

  name       = "secrets-store-csi-driver"
  repository = "https://kubernetes-sigs.github.io/secrets-store-csi-driver/charts"
  chart      = "secrets-store-csi-driver"
  version    = "1.3.4"
  namespace  = "kube-system"

  set {
    name  = "syncSecret.enabled"
    value = "true"
  }

  set {
    name  = "enableSecretRotation"
    value = "true"
  }
}

# AWS Provider for Secrets Store CSI Driver
resource "helm_release" "secrets_store_csi_driver_provider_aws" {
  count = var.enable_secrets_store_csi ? 1 : 0

  name       = "secrets-store-csi-driver-provider-aws"
  repository = "https://aws.github.io/secrets-store-csi-driver-provider-aws"
  chart      = "secrets-store-csi-driver-provider-aws"
  version    = "0.3.4"
  namespace  = "kube-system"

  depends_on = [helm_release.secrets_store_csi_driver]
}

# ArgoCD
resource "helm_release" "argocd" {
  count = var.enable_argocd ? 1 : 0

  name       = "argocd"
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = "5.51.6"
  namespace  = "argocd"

  create_namespace = true

  # Server configuration
  set {
    name  = "server.service.type"
    value = "ClusterIP"
  }

  # Configure server extra args
  dynamic "set" {
    for_each = var.argocd_server_extra_args
    content {
      name  = "server.extraArgs[${set.key}]"
      value = set.value
    }
  }

  # Ingress configuration
  set {
    name  = "server.ingress.enabled"
    value = var.argocd_server_ingress_enabled
  }

  set {
    name  = "server.ingress.ingressClassName"
    value = "nginx"
  }

  dynamic "set" {
    for_each = var.argocd_server_ingress_enabled ? [var.argocd_server_ingress_host] : []
    content {
      name  = "server.ingress.hosts[0]"
      value = set.value
    }
  }

  # TLS configuration for ingress
  dynamic "set" {
    for_each = var.argocd_server_ingress_enabled ? [var.argocd_server_ingress_host] : []
    content {
      name  = "server.ingress.tls[0].hosts[0]"
      value = set.value
    }
  }

  dynamic "set" {
    for_each = var.argocd_server_ingress_enabled ? [var.argocd_server_ingress_host] : []
    content {
      name  = "server.ingress.tls[0].secretName"
      value = "${replace(set.value, ".", "-")}-tls"
    }
  }

  # Ingress annotations
  set {
    name  = "server.ingress.annotations.cert-manager\\.io/cluster-issuer"
    value = "letsencrypt-prod"
  }

  set {
    name  = "server.ingress.annotations.nginx\\.ingress\\.kubernetes\\.io/ssl-redirect"
    value = "true"
  }

  set {
    name  = "server.ingress.annotations.nginx\\.ingress\\.kubernetes\\.io/backend-protocol"
    value = "GRPC"
  }

  # Admin password configuration
  dynamic "set" {
    for_each = var.argocd_admin_password != "" ? [var.argocd_admin_password] : []
    content {
      name  = "configs.secret.argocdServerAdminPassword"
      value = bcrypt(set.value)
    }
  }

  # Configure RBAC
  set {
    name  = "server.rbacConfig.policy\\.default"
    value = "role:readonly"
  }

  set {
    name  = "server.rbacConfig.policy\\.csv"
    value = "p, role:admin, applications, *, */*, allow\\np, role:admin, clusters, *, *, allow\\np, role:admin, repositories, *, *, allow\\ng, argocd-admins, role:admin"
  }

  # Resource limits and requests
  set {
    name  = "server.resources.limits.cpu"
    value = "500m"
  }

  set {
    name  = "server.resources.limits.memory"
    value = "512Mi"
  }

  set {
    name  = "server.resources.requests.cpu"
    value = "250m"
  }

  set {
    name  = "server.resources.requests.memory"
    value = "256Mi"
  }

  set {
    name  = "controller.resources.limits.cpu"
    value = "1000m"
  }

  set {
    name  = "controller.resources.limits.memory"
    value = "1Gi"
  }

  set {
    name  = "controller.resources.requests.cpu"
    value = "500m"
  }

  set {
    name  = "controller.resources.requests.memory"
    value = "512Mi"
  }

  set {
    name  = "repoServer.resources.limits.cpu"
    value = "500m"
  }

  set {
    name  = "repoServer.resources.limits.memory"
    value = "512Mi"
  }

  set {
    name  = "repoServer.resources.requests.cpu"
    value = "250m"
  }

  set {
    name  = "repoServer.resources.requests.memory"
    value = "256Mi"
  }

  # Redis configuration
  set {
    name  = "redis.resources.limits.cpu"
    value = "200m"
  }

  set {
    name  = "redis.resources.limits.memory"
    value = "256Mi"
  }

  set {
    name  = "redis.resources.requests.cpu"
    value = "100m"
  }

  set {
    name  = "redis.resources.requests.memory"
    value = "128Mi"
  }

  # Enable notifications controller
  set {
    name  = "notifications.enabled"
    value = "true"
  }

  # ApplicationSet controller
  set {
    name  = "applicationSet.enabled"
    value = "true"
  }

  depends_on = [helm_release.nginx_ingress, helm_release.cert_manager]
}

# Data source for current AWS region
data "aws_region" "current" {} 