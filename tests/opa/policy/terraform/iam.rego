package terraform.iam

import rego.v1

# --------------------------------------------------------------------------
# IAM Policy Actions
# --------------------------------------------------------------------------

# Deny IAM policies with wildcard actions (Action: "*")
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

# Deny IAM role policies with wildcard actions
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_role_policy"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	statement.Action[_] == "*"
	msg := sprintf("IAM role policy %s must not use wildcard (*) actions", [resource.address])
}

# --------------------------------------------------------------------------
# IAM Policy Resources
# --------------------------------------------------------------------------

# Warn on IAM policies with wildcard resources (Resource: "*")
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

# --------------------------------------------------------------------------
# IAM Trust Policy (AssumeRole)
# --------------------------------------------------------------------------

# Deny IAM roles assumable by any principal (Principal: "*")
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_role"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.assume_role_policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	statement.Principal == "*"
	msg := sprintf("IAM role %s must not allow any principal (*) to assume it", [resource.address])
}

# Deny IAM roles with AWS principal set to wildcard
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_role"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.assume_role_policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	statement.Principal.AWS == "*"
	msg := sprintf("IAM role %s must not allow wildcard AWS principal", [resource.address])
}

# --------------------------------------------------------------------------
# IRSA Validation
# --------------------------------------------------------------------------

# Warn if IRSA roles lack the aud condition (should require sts.amazonaws.com)
warn contains msg if {
	resource := input.resource_changes[_]
	resource.type == "aws_iam_role"
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.assume_role_policy)
	statement := policy.Statement[_]
	statement.Action == "sts:AssumeRoleWithWebIdentity"
	not has_aud_condition(statement)
	msg := sprintf("IRSA role %s should have an :aud condition for sts.amazonaws.com", [resource.address])
}

has_aud_condition(statement) if {
	condition := statement.Condition.StringEquals
	some key
	condition[key]
	endswith(key, ":aud")
}

# --------------------------------------------------------------------------
# Dangerous Actions
# --------------------------------------------------------------------------

# Deny IAM policies that allow iam:* (full IAM control)
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type in {"aws_iam_policy", "aws_iam_role_policy"}
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	action := statement.Action[_]
	action == "iam:*"
	msg := sprintf("Policy %s must not grant iam:* — use specific IAM actions", [resource.address])
}

# Deny policies that allow sts:AssumeRole with wildcard resource
deny contains msg if {
	resource := input.resource_changes[_]
	resource.type in {"aws_iam_policy", "aws_iam_role_policy"}
	resource.change.actions[_] == "create"
	policy := json.unmarshal(resource.change.after.policy)
	statement := policy.Statement[_]
	statement.Effect == "Allow"
	action := statement.Action[_]
	action == "sts:AssumeRole"
	statement.Resource == "*"
	msg := sprintf("Policy %s allows sts:AssumeRole on * — scope to specific role ARNs", [resource.address])
}
