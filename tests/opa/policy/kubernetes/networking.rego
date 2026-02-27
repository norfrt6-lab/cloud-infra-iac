package kubernetes.networking

import rego.v1

# Deny Services of type LoadBalancer (should use Ingress instead)
deny contains msg if {
	input.kind == "Service"
	input.spec.type == "LoadBalancer"
	msg := sprintf("Service %s should use ClusterIP with Ingress instead of LoadBalancer type", [input.metadata.name])
}

# Deny Ingress without TLS
warn contains msg if {
	input.kind == "Ingress"
	not input.spec.tls
	msg := sprintf("Ingress %s should have TLS configured", [input.metadata.name])
}

# Deny namespaces without NetworkPolicy
# (checked separately via conftest against full manifest sets)
