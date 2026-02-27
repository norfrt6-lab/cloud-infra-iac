variable "name_prefix" {
  description = "Prefix for resource names"
  type        = string
}

variable "eks_cluster_name" {
  description = "EKS cluster name for log group"
  type        = string
}

variable "rds_instance_id" {
  description = "RDS instance identifier for alarms"
  type        = string
}
