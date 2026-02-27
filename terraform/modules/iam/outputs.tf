output "cluster_autoscaler_role_arn" {
  description = "IAM role ARN for cluster autoscaler"
  value       = aws_iam_role.cluster_autoscaler.arn
}

output "external_secrets_role_arn" {
  description = "IAM role ARN for external secrets operator"
  value       = aws_iam_role.external_secrets.arn
}

output "alb_controller_role_arn" {
  description = "IAM role ARN for ALB ingress controller"
  value       = aws_iam_role.alb_controller.arn
}
