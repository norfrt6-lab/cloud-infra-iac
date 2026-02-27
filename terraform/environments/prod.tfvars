# Production Environment

environment = "prod"
aws_region  = "us-east-1"

# Networking
vpc_cidr           = "10.2.0.0/16"
single_nat_gateway = false # HA — one NAT per AZ in production

# EKS
eks_cluster_version     = "1.29"
eks_node_instance_types = ["t3.xlarge"]
eks_node_desired_size   = 3
eks_node_min_size       = 3
eks_node_max_size       = 10

# RDS
rds_instance_class    = "db.r6g.large"
rds_allocated_storage = 100
rds_multi_az          = true # HA — multi-AZ in production

# ElastiCache
elasticache_node_type       = "cache.r6g.large"
elasticache_num_cache_nodes = 2

# ECR
ecr_repositories = ["sample-app"]

# Tags
additional_tags = {
  CostCenter = "production"
}
