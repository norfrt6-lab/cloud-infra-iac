locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = merge(
    {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
      Repository  = "cloud-infra-iac"
    },
    var.additional_tags
  )

  # Subnet CIDR calculations
  # Public:   10.0.1.0/24, 10.0.2.0/24, 10.0.3.0/24
  # Private:  10.0.11.0/24, 10.0.12.0/24, 10.0.13.0/24
  # Isolated: 10.0.21.0/24, 10.0.22.0/24, 10.0.23.0/24
  public_subnet_cidrs  = [for i in range(length(var.availability_zones)) : cidrsubnet(var.vpc_cidr, 8, i + 1)]
  private_subnet_cidrs = [for i in range(length(var.availability_zones)) : cidrsubnet(var.vpc_cidr, 8, i + 11)]
  isolated_subnet_cidrs = [for i in range(length(var.availability_zones)) : cidrsubnet(var.vpc_cidr, 8, i + 21)]
}
