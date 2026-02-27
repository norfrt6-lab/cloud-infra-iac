package terraform.encryption

import rego.v1

# Deny S3 buckets without server-side encryption
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_s3_bucket_server_side_encryption_configuration"
	not resource.change.after
	msg := sprintf("S3 bucket %s must have server-side encryption configured", [resource.address])
}

# Deny RDS instances without encryption at rest
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_db_instance"
	resource.change.after.storage_encrypted != true
	msg := sprintf("RDS instance %s must have storage encryption enabled", [resource.address])
}

# Deny ECR repositories without encryption
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_ecr_repository"
	not resource.change.after.encryption_configuration
	msg := sprintf("ECR repository %s must have encryption configured", [resource.address])
}
