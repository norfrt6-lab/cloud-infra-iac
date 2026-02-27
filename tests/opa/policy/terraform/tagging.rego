package terraform.tagging

import rego.v1

# Resources that must have Name tags
taggable_types := {
	"aws_vpc",
	"aws_subnet",
	"aws_security_group",
	"aws_nat_gateway",
	"aws_internet_gateway",
	"aws_s3_bucket",
	"aws_ecr_repository",
	"aws_db_instance",
	"aws_elasticache_cluster",
	"aws_eks_cluster",
	"aws_eks_node_group",
}

# Deny taggable resources without a Name tag
deny contains msg if {
	resource := input.resource_changes[_]
	taggable_types[resource.type]
	resource.change.actions[_] == "create"
	not resource.change.after.tags.Name
	msg := sprintf("Resource %s of type %s must have a Name tag", [resource.address, resource.type])
}
