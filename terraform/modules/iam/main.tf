# -----------------------------------------------------------------------------
# Cluster Autoscaler IRSA
# -----------------------------------------------------------------------------

resource "aws_iam_role" "cluster_autoscaler" {
  name = "${var.name_prefix}-cluster-autoscaler-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = var.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.oidc_provider_url}:sub" = "system:serviceaccount:kube-system:cluster-autoscaler"
            "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "cluster_autoscaler" {
  name   = "${var.name_prefix}-cluster-autoscaler-policy"
  role   = aws_iam_role.cluster_autoscaler.id
  policy = file("${path.module}/policies/cluster-autoscaler.json")
}

# -----------------------------------------------------------------------------
# External Secrets Operator IRSA
# -----------------------------------------------------------------------------

resource "aws_iam_role" "external_secrets" {
  name = "${var.name_prefix}-external-secrets-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = var.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.oidc_provider_url}:sub" = "system:serviceaccount:external-secrets:external-secrets"
            "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "external_secrets" {
  name   = "${var.name_prefix}-external-secrets-policy"
  role   = aws_iam_role.external_secrets.id
  policy = file("${path.module}/policies/external-secrets.json")
}

# -----------------------------------------------------------------------------
# ALB Ingress Controller IRSA
# -----------------------------------------------------------------------------

resource "aws_iam_role" "alb_controller" {
  name = "${var.name_prefix}-alb-controller-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = var.oidc_provider_arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${var.oidc_provider_url}:sub" = "system:serviceaccount:ingress:aws-load-balancer-controller"
            "${var.oidc_provider_url}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "alb_controller" {
  name   = "${var.name_prefix}-alb-controller-policy"
  role   = aws_iam_role.alb_controller.id
  policy = file("${path.module}/policies/alb-controller.json")
}
