package terraform.networking

import rego.v1

# Deny VPCs without DNS support
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_vpc"
	resource.change.after.enable_dns_support != true
	msg := sprintf("VPC %s must have DNS support enabled", [resource.address])
}

# Deny VPCs without DNS hostnames
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_vpc"
	resource.change.after.enable_dns_hostnames != true
	msg := sprintf("VPC %s must have DNS hostnames enabled for EKS", [resource.address])
}

# Deny public subnets without EKS tagging
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_subnet"
	resource.change.after.map_public_ip_on_launch == true
	not resource.change.after.tags["kubernetes.io/role/elb"]
	msg := sprintf("Public subnet %s must have kubernetes.io/role/elb tag for EKS", [resource.address])
}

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

# Deny RDS instances that are publicly accessible
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_db_instance"
	resource.change.after.publicly_accessible == true
	msg := sprintf("RDS instance %s must not be publicly accessible", [resource.address])
}
