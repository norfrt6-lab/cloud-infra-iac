package kubernetes.rbac

import rego.v1

# Deny ClusterRoleBindings to cluster-admin for non-system accounts
deny contains msg if {
	input.kind == "ClusterRoleBinding"
	input.roleRef.name == "cluster-admin"
	subject := input.subjects[_]
	not startswith(subject.name, "system:")
	msg := sprintf("ClusterRoleBinding %s grants cluster-admin to non-system subject %s", [input.metadata.name, subject.name])
}

# Warn on Roles with wildcard verbs
warn contains msg if {
	input.kind == "Role"
	rule := input.rules[_]
	rule.verbs[_] == "*"
	msg := sprintf("Role %s uses wildcard verbs — consider restricting to specific verbs", [input.metadata.name])
}

# Warn on ClusterRoles with wildcard resources
warn contains msg if {
	input.kind == "ClusterRole"
	rule := input.rules[_]
	rule.resources[_] == "*"
	msg := sprintf("ClusterRole %s uses wildcard resources — consider restricting", [input.metadata.name])
}

# Deny Roles that grant secrets access with delete verb
deny contains msg if {
	input.kind == "Role"
	rule := input.rules[_]
	rule.resources[_] == "secrets"
	rule.verbs[_] == "delete"
	msg := sprintf("Role %s should not allow deleting secrets", [input.metadata.name])
}
