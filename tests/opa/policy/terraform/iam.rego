package terraform.iam

import rego.v1

# Deny IAM policies with wildcard actions
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_policy"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	statement.Action[_] == "*"
	msg := sprintf("IAM policy %s must not use wildcard (*) actions", [resource.address])
}

# Deny IAM policies with wildcard resources (except specific managed policies)
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_role_policy"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	statement.Resource == "*"
	msg := sprintf("IAM role policy %s uses wildcard resource — ensure this is intentional", [resource.address])
}
