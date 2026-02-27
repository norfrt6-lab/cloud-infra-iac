package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestEKSModule(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/eks",
		Vars: map[string]interface{}{
			"name_prefix":         "test-infra",
			"cluster_version":     "1.29",
			"vpc_id":              "vpc-12345678",
			"private_subnet_ids":  []string{"subnet-aaa", "subnet-bbb", "subnet-ccc"},
			"node_instance_types": []string{"t3.medium"},
			"node_desired_size":   2,
			"node_min_size":       2,
			"node_max_size":       5,
			"eks_security_group_id": "sg-12345678",
		},
		PlanFilePath: "./eks.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify EKS cluster
	cluster := plan.ResourcePlannedValuesMap["aws_eks_cluster.main"]
	require.NotNil(t, cluster, "EKS cluster should exist")
	assert.Equal(t, "test-infra-cluster", cluster.AttributeValues["name"])
	assert.Equal(t, "1.29", cluster.AttributeValues["version"])

	// Verify all log types are enabled (security best practice)
	enabledLogTypes := cluster.AttributeValues["enabled_cluster_log_types"].([]interface{})
	expectedLogs := []string{"api", "audit", "authenticator", "controllerManager", "scheduler"}
	assert.Len(t, enabledLogTypes, len(expectedLogs), "All 5 EKS log types should be enabled")
	for _, expected := range expectedLogs {
		assert.Contains(t, enabledLogTypes, expected,
			"EKS cluster should have %s logging enabled", expected)
	}

	// Verify managed node group
	nodeGroup := plan.ResourcePlannedValuesMap["aws_eks_node_group.general"]
	require.NotNil(t, nodeGroup, "EKS managed node group should exist")

	// Verify node group scaling config
	scalingConfig := nodeGroup.AttributeValues["scaling_config"].([]interface{})
	scaling := scalingConfig[0].(map[string]interface{})
	assert.Equal(t, float64(2), scaling["desired_size"])
	assert.Equal(t, float64(2), scaling["min_size"])
	assert.Equal(t, float64(5), scaling["max_size"])

	// Verify OIDC provider for IRSA
	oidc := plan.ResourcePlannedValuesMap["aws_iam_openid_connect_provider.eks"]
	require.NotNil(t, oidc, "OIDC provider should exist for IRSA")

	// Verify IAM roles exist (resource names from iam.tf)
	clusterRole := plan.ResourcePlannedValuesMap["aws_iam_role.cluster"]
	require.NotNil(t, clusterRole, "EKS cluster IAM role should exist")

	nodeRole := plan.ResourcePlannedValuesMap["aws_iam_role.node"]
	require.NotNil(t, nodeRole, "EKS node IAM role should exist")

	// Verify EKS addons (resource names from addons.tf use underscores)
	addonResources := map[string]string{
		"coredns":        "aws_eks_addon.coredns",
		"kube-proxy":     "aws_eks_addon.kube_proxy",
		"vpc-cni":        "aws_eks_addon.vpc_cni",
		"ebs-csi-driver": "aws_eks_addon.ebs_csi_driver",
	}
	for addonName, resourceKey := range addonResources {
		resource := plan.ResourcePlannedValuesMap[resourceKey]
		require.NotNil(t, resource, "EKS addon %s (%s) should exist in plan", addonName, resourceKey)
	}

	// Verify minimum resource count: cluster + node group + 2 IAM roles +
	// 3 IAM policy attachments + OIDC + 4 addons + EBS CSI role = ~12+
	assert.GreaterOrEqual(t, len(plan.ResourcePlannedValuesMap), 10,
		"EKS module should create at least 10 resources")
}
