# -----------------------------------------------------------------------------
# Networking — VPC, Subnets, NAT, Security Groups
# -----------------------------------------------------------------------------

module "networking" {
  source = "./modules/networking"

  name_prefix         = local.name_prefix
  vpc_cidr            = var.vpc_cidr
  availability_zones  = var.availability_zones
  public_subnet_cidrs  = local.public_subnet_cidrs
  private_subnet_cidrs = local.private_subnet_cidrs
  isolated_subnet_cidrs = local.isolated_subnet_cidrs
  single_nat_gateway  = var.single_nat_gateway
  eks_cluster_name    = "${local.name_prefix}-cluster"
}

# -----------------------------------------------------------------------------
# EKS — Kubernetes Cluster
# -----------------------------------------------------------------------------

module "eks" {
  source = "./modules/eks"

  name_prefix         = local.name_prefix
  cluster_version     = var.eks_cluster_version
  vpc_id              = module.networking.vpc_id
  private_subnet_ids  = module.networking.private_subnet_ids
  node_instance_types = var.eks_node_instance_types
  node_desired_size   = var.eks_node_desired_size
  node_min_size       = var.eks_node_min_size
  node_max_size       = var.eks_node_max_size
  eks_security_group_id = module.networking.eks_security_group_id
}

# -----------------------------------------------------------------------------
# IAM — IRSA Roles for K8s Service Accounts
# -----------------------------------------------------------------------------

module "iam" {
  source = "./modules/iam"

  name_prefix       = local.name_prefix
  oidc_provider_arn = module.eks.oidc_provider_arn
  oidc_provider_url = module.eks.oidc_provider_url
}

# -----------------------------------------------------------------------------
# RDS — PostgreSQL Database
# -----------------------------------------------------------------------------

module "rds" {
  source = "./modules/rds"

  name_prefix       = local.name_prefix
  instance_class    = var.rds_instance_class
  allocated_storage = var.rds_allocated_storage
  multi_az          = var.rds_multi_az
  db_name           = var.rds_db_name
  subnet_ids        = module.networking.isolated_subnet_ids
  security_group_id = module.networking.rds_security_group_id
}

# -----------------------------------------------------------------------------
# ElastiCache — Redis
# -----------------------------------------------------------------------------

module "elasticache" {
  source = "./modules/elasticache"

  name_prefix     = local.name_prefix
  node_type       = var.elasticache_node_type
  num_cache_nodes = var.elasticache_num_cache_nodes
  subnet_ids      = module.networking.isolated_subnet_ids
  security_group_id = module.networking.redis_security_group_id
}

# -----------------------------------------------------------------------------
# S3 — Storage Buckets
# -----------------------------------------------------------------------------

module "s3" {
  source = "./modules/s3"

  name_prefix = local.name_prefix
  environment = var.environment
}

# -----------------------------------------------------------------------------
# ECR — Container Registry
# -----------------------------------------------------------------------------

module "ecr" {
  source = "./modules/ecr"

  name_prefix  = local.name_prefix
  repositories = var.ecr_repositories
}

# -----------------------------------------------------------------------------
# Monitoring — CloudWatch + SNS
# -----------------------------------------------------------------------------

module "monitoring" {
  source = "./modules/monitoring"

  name_prefix      = local.name_prefix
  eks_cluster_name = module.eks.cluster_name
  rds_instance_id  = module.rds.instance_id
}
