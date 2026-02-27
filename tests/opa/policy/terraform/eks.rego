package terraform.eks

import rego.v1

# --------------------------------------------------------------------------
# EKS Cluster Configuration
# --------------------------------------------------------------------------

# Deny EKS clusters without all log types enabled
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_eks_cluster"
	resource.change.actions[_] == "create"
	log_types := resource.change.after.enabled_cluster_log_types
	count(log_types) < 5
	msg := sprintf("EKS cluster %s should enable all 5 log types (api, audit, authenticator, controllerManager, scheduler)", [resource.address])
}

# Deny EKS clusters without audit logging specifically
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_eks_cluster"
	resource.change.actions[_] == "create"
	log_types := {lt | lt := resource.change.after.enabled_cluster_log_types[_]}
	not log_types["audit"]
	msg := sprintf("EKS cluster %s must have audit logging enabled", [resource.address])
}

# Warn if EKS public endpoint is enabled
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_eks_cluster"
	resource.change.actions[_] == "create"
	vpc_config := resource.change.after.vpc_config[_]
	vpc_config.endpoint_public_access == true
	msg := sprintf("EKS cluster %s has public endpoint enabled — consider disabling for production", [resource.address])
}

# --------------------------------------------------------------------------
# EKS Node Groups
# --------------------------------------------------------------------------

# Warn on node groups with min_size of 0
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_eks_node_group"
	resource.change.actions[_] == "create"
	scaling := resource.change.after.scaling_config[_]
	scaling.min_size == 0
	msg := sprintf("EKS node group %s has min_size=0 — ensure this is intentional", [resource.address])
}

# Deny node groups where desired < min (invalid config)
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_eks_node_group"
	resource.change.actions[_] == "create"
	scaling := resource.change.after.scaling_config[_]
	scaling.desired_size < scaling.min_size
	msg := sprintf("EKS node group %s has desired_size (%d) < min_size (%d)", [resource.address, scaling.desired_size, scaling.min_size])
}

# --------------------------------------------------------------------------
# OIDC Provider
# --------------------------------------------------------------------------

# Warn if no OIDC provider is created alongside an EKS cluster
warn contains msg if {
	cluster := input.resource_changes[_]
	cluster.type == "aws_eks_cluster"
	cluster.change.actions[_] == "create"
	not has_oidc_provider
	msg := "EKS cluster is being created without an OIDC provider — IRSA will not work"
}

has_oidc_provider if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_openid_connect_provider"
}
