# Staging Environment

environment = "staging"
aws_region  = "us-east-1"

# Networking
vpc_cidr           = "10.1.0.0/16"
single_nat_gateway = true # Still single NAT for staging

# EKS
eks_cluster_version     = "1.29"
eks_node_instance_types = ["t3.large"]
eks_node_desired_size   = 2
eks_node_min_size       = 2
eks_node_max_size       = 6

# RDS
rds_instance_class    = "db.t3.small"
rds_allocated_storage = 50
rds_multi_az          = false

# ElastiCache
elasticache_node_type       = "cache.t3.small"
elasticache_num_cache_nodes = 1

# ECR
ecr_repositories = ["sample-app"]

# Tags
additional_tags = {
  CostCenter = "staging"
}
