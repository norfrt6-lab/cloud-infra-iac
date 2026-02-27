package test

import (
	"fmt"
	"testing"

	"github.com/gruntwork-io/terratest/modules/aws"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// E2E tests that validate real AWS resources. These are expensive and slow
// (~20 min for EKS), so they are skipped by default. Run with:
//
//	go test -v -run TestE2E -timeout 45m -tags=e2e ./...
//
// Prerequisites:
//   - AWS credentials configured (AWS_PROFILE or env vars)
//   - Sufficient IAM permissions to create VPC, EKS, and IAM resources

func TestE2ENetworkingModule(t *testing.T) {
	if testing.Short() {
		t.Skip("Skipping e2e test in short mode")
	}

	t.Parallel()

	awsRegion := "us-east-1"
	uniqueID := fmt.Sprintf("e2e-test-%s", aws.GetRandomRegion(t, nil, nil)[:4])

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/networking",
		Vars: map[string]interface{}{
			"name_prefix":           uniqueID,
			"vpc_cidr":              "10.99.0.0/16",
			"availability_zones":    []string{awsRegion + "a", awsRegion + "b"},
			"public_subnet_cidrs":   []string{"10.99.1.0/24", "10.99.2.0/24"},
			"private_subnet_cidrs":  []string{"10.99.11.0/24", "10.99.12.0/24"},
			"isolated_subnet_cidrs": []string{"10.99.21.0/24", "10.99.22.0/24"},
			"single_nat_gateway":    true,
			"eks_cluster_name":      uniqueID + "-cluster",
		},
		EnvVars: map[string]string{
			"AWS_DEFAULT_REGION": awsRegion,
		},
	})

	defer terraform.Destroy(t, terraformOptions)
	terraform.InitAndApply(t, terraformOptions)

	// Validate VPC was actually created
	vpcID := terraform.Output(t, terraformOptions, "vpc_id")
	require.NotEmpty(t, vpcID, "VPC ID should not be empty")

	// Validate subnets span multiple AZs
	publicSubnetIDs := terraform.OutputList(t, terraformOptions, "public_subnet_ids")
	assert.Len(t, publicSubnetIDs, 2, "Should create 2 public subnets")

	privateSubnetIDs := terraform.OutputList(t, terraformOptions, "private_subnet_ids")
	assert.Len(t, privateSubnetIDs, 2, "Should create 2 private subnets")

	isolatedSubnetIDs := terraform.OutputList(t, terraformOptions, "isolated_subnet_ids")
	assert.Len(t, isolatedSubnetIDs, 2, "Should create 2 isolated subnets")

	// Validate security groups were created
	eksSGID := terraform.Output(t, terraformOptions, "eks_security_group_id")
	require.NotEmpty(t, eksSGID, "EKS security group should exist")

	rdsSGID := terraform.Output(t, terraformOptions, "rds_security_group_id")
	require.NotEmpty(t, rdsSGID, "RDS security group should exist")
}

func TestE2EEKS_OIDCProvider(t *testing.T) {
	if testing.Short() {
		t.Skip("Skipping e2e test in short mode — EKS takes ~15 min to provision")
	}

	t.Parallel()

	awsRegion := "us-east-1"

	// Step 1: Create networking first (EKS depends on it)
	networkingOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/networking",
		Vars: map[string]interface{}{
			"name_prefix":           "e2e-oidc",
			"vpc_cidr":              "10.98.0.0/16",
			"availability_zones":    []string{awsRegion + "a", awsRegion + "b"},
			"public_subnet_cidrs":   []string{"10.98.1.0/24", "10.98.2.0/24"},
			"private_subnet_cidrs":  []string{"10.98.11.0/24", "10.98.12.0/24"},
			"isolated_subnet_cidrs": []string{"10.98.21.0/24", "10.98.22.0/24"},
			"single_nat_gateway":    true,
			"eks_cluster_name":      "e2e-oidc-cluster",
		},
		EnvVars: map[string]string{
			"AWS_DEFAULT_REGION": awsRegion,
		},
	})

	defer terraform.Destroy(t, networkingOptions)
	terraform.InitAndApply(t, networkingOptions)

	vpcID := terraform.Output(t, networkingOptions, "vpc_id")
	privateSubnetIDs := terraform.OutputList(t, networkingOptions, "private_subnet_ids")
	eksSGID := terraform.Output(t, networkingOptions, "eks_security_group_id")

	// Step 2: Create EKS cluster
	eksOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/eks",
		Vars: map[string]interface{}{
			"name_prefix":           "e2e-oidc",
			"cluster_version":       "1.29",
			"vpc_id":                vpcID,
			"private_subnet_ids":    privateSubnetIDs,
			"node_instance_types":   []string{"t3.medium"},
			"node_desired_size":     2,
			"node_min_size":         1,
			"node_max_size":         3,
			"eks_security_group_id": eksSGID,
		},
		EnvVars: map[string]string{
			"AWS_DEFAULT_REGION": awsRegion,
		},
	})

	defer terraform.Destroy(t, eksOptions)
	terraform.InitAndApply(t, eksOptions)

	// Validate OIDC provider was created (the critical IRSA requirement)
	oidcProviderARN := terraform.Output(t, eksOptions, "oidc_provider_arn")
	require.NotEmpty(t, oidcProviderARN, "OIDC provider ARN should not be empty")
	assert.Contains(t, oidcProviderARN, "oidc-provider", "OIDC ARN should contain oidc-provider")

	// Validate OIDC URL is set
	oidcProviderURL := terraform.Output(t, eksOptions, "oidc_provider_url")
	require.NotEmpty(t, oidcProviderURL, "OIDC provider URL should not be empty")
	assert.Contains(t, oidcProviderURL, "oidc.eks", "OIDC URL should be an EKS OIDC endpoint")

	// Validate cluster endpoint
	clusterEndpoint := terraform.Output(t, eksOptions, "cluster_endpoint")
	require.NotEmpty(t, clusterEndpoint)
	assert.Contains(t, clusterEndpoint, "https://", "Cluster endpoint should be HTTPS")

	// Validate cluster version
	clusterVersion := terraform.Output(t, eksOptions, "cluster_version")
	assert.Equal(t, "1.29", clusterVersion)

	// Validate node group was created
	nodeGroupName := terraform.Output(t, eksOptions, "node_group_name")
	require.NotEmpty(t, nodeGroupName, "Node group should be created")
}
