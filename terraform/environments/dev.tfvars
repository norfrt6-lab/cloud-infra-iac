# Development Environment

environment = "dev"
aws_region  = "us-east-1"

# Networking
vpc_cidr           = "10.0.0.0/16"
single_nat_gateway = true # Cost savings — single NAT for dev

# EKS
eks_cluster_version     = "1.29"
eks_node_instance_types = ["t3.medium"]
eks_node_desired_size   = 2
eks_node_min_size       = 2
eks_node_max_size       = 4

# RDS
rds_instance_class    = "db.t3.micro"
rds_allocated_storage = 20
rds_multi_az          = false # Cost savings — single AZ for dev

# ElastiCache
elasticache_node_type       = "cache.t3.micro"
elasticache_num_cache_nodes = 1

# ECR
ecr_repositories = ["sample-app"]

# Tags
additional_tags = {
  CostCenter = "development"
}
