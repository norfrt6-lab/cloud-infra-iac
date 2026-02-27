package kubernetes.security

import rego.v1

# Deny containers running as root
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	container.securityContext.runAsRoot == true
	msg := sprintf("Container %s in Deployment %s must not run as root", [container.name, input.metadata.name])
}

# Deny containers without resource limits
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	not container.resources.limits
	msg := sprintf("Container %s in Deployment %s must have resource limits defined", [container.name, input.metadata.name])
}

# Deny containers without resource requests
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	not container.resources.requests
	msg := sprintf("Container %s in Deployment %s must have resource requests defined", [container.name, input.metadata.name])
}

# Deny containers without readiness probes
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	not container.readinessProbe
	msg := sprintf("Container %s in Deployment %s must have a readiness probe", [container.name, input.metadata.name])
}

# Deny containers without liveness probes
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	not container.livenessProbe
	msg := sprintf("Container %s in Deployment %s must have a liveness probe", [container.name, input.metadata.name])
}

# Deny containers using latest tag
deny contains msg if {
	input.kind == "Deployment"
	container := input.spec.template.spec.containers[_]
	endswith(container.image, ":latest")
	msg := sprintf("Container %s in Deployment %s should not use :latest tag", [container.name, input.metadata.name])
}
