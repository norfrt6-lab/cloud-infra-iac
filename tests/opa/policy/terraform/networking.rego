package terraform.networking

import rego.v1

# --------------------------------------------------------------------------
# VPC Configuration
# --------------------------------------------------------------------------

# Deny VPCs without DNS support
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_vpc"
	resource.change.after.enable_dns_support != true
	msg := sprintf("VPC %s must have DNS support enabled", [resource.address])
}

# Deny VPCs without DNS hostnames (required for EKS)
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_vpc"
	resource.change.after.enable_dns_hostnames != true
	msg := sprintf("VPC %s must have DNS hostnames enabled for EKS", [resource.address])
}

# Deny VPCs with overly large CIDR blocks
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_vpc"
	resource.change.actions[_] == "create"
	cidr := resource.change.after.cidr_block
	startswith(cidr, "10.0.0.0/8")
	msg := sprintf("VPC %s uses a /8 CIDR — consider a smaller allocation like /16", [resource.address])
}

# --------------------------------------------------------------------------
# Subnet Tagging
# --------------------------------------------------------------------------

# Deny public subnets without EKS load balancer tag
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_subnet"
	resource.change.after.map_public_ip_on_launch == true
	not resource.change.after.tags["kubernetes.io/role/elb"]
	msg := sprintf("Public subnet %s must have kubernetes.io/role/elb tag for EKS", [resource.address])
}

# --------------------------------------------------------------------------
# Security Groups
# --------------------------------------------------------------------------

# Deny security groups with unrestricted SSH access
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_security_group"
	ingress := resource.change.after.ingress[_]
	ingress.from_port <= 22
	ingress.to_port >= 22
	ingress.cidr_blocks[_] == "0.0.0.0/0"
	msg := sprintf("Security group %s must not allow SSH (port 22) from 0.0.0.0/0", [resource.address])
}

# Deny security groups with unrestricted RDP access
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_security_group"
	ingress := resource.change.after.ingress[_]
	ingress.from_port <= 3389
	ingress.to_port >= 3389
	ingress.cidr_blocks[_] == "0.0.0.0/0"
	msg := sprintf("Security group %s must not allow RDP (port 3389) from 0.0.0.0/0", [resource.address])
}

# Deny security groups that open all ports to the internet
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_security_group"
	ingress := resource.change.after.ingress[_]
	ingress.from_port == 0
	ingress.to_port == 0
	ingress.protocol == "-1"
	ingress.cidr_blocks[_] == "0.0.0.0/0"
	msg := sprintf("Security group %s must not allow all traffic from 0.0.0.0/0", [resource.address])
}

# Warn on security groups with overly permissive port ranges
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_security_group"
	ingress := resource.change.after.ingress[_]
	port_range := ingress.to_port - ingress.from_port
	port_range > 1000
	ingress.cidr_blocks[_] == "0.0.0.0/0"
	msg := sprintf("Security group %s opens %d ports to the internet — consider narrowing", [resource.address, port_range])
}

# --------------------------------------------------------------------------
# Database Access
# --------------------------------------------------------------------------

# Deny RDS instances that are publicly accessible
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_db_instance"
	resource.change.after.publicly_accessible == true
	msg := sprintf("RDS instance %s must not be publicly accessible", [resource.address])
}

# Deny ElastiCache clusters without a subnet group
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_elasticache_cluster"
	resource.change.actions[_] == "create"
	not resource.change.after.subnet_group_name
	msg := sprintf("ElastiCache cluster %s should use a dedicated subnet group in private subnets", [resource.address])
}

# --------------------------------------------------------------------------
# Flow Logs
# --------------------------------------------------------------------------

# Warn if no VPC flow logs are being created alongside a VPC
warn contains msg if {
	vpc := input.resource_changes[_]
	vpc.type == "aws_vpc"
	vpc.change.actions[_] == "create"
	not has_flow_log
	msg := "VPC is being created without VPC Flow Logs — consider adding aws_flow_log"
}

has_flow_log if {
	resource := input.resource_changes[_]
	resource.type == "aws_flow_log"
}
