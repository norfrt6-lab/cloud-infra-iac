package test

import (
	"fmt"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestNetworkingModule(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/networking",
		Vars: map[string]interface{}{
			"name_prefix":           "test-infra",
			"vpc_cidr":              "10.0.0.0/16",
			"availability_zones":    []string{"us-east-1a", "us-east-1b", "us-east-1c"},
			"public_subnet_cidrs":   []string{"10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"},
			"private_subnet_cidrs":  []string{"10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"},
			"isolated_subnet_cidrs": []string{"10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"},
			"single_nat_gateway":    true,
			"eks_cluster_name":      "test-infra-cluster",
		},
		PlanFilePath: "./networking.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify VPC is created with correct CIDR
	vpc := plan.ResourcePlannedValuesMap["aws_vpc.main"]
	require.NotNil(t, vpc, "VPC resource should exist in plan")
	assert.Equal(t, "10.0.0.0/16", vpc.AttributeValues["cidr_block"])
	assert.Equal(t, true, vpc.AttributeValues["enable_dns_hostnames"])
	assert.Equal(t, true, vpc.AttributeValues["enable_dns_support"])

	// Verify 3 public subnets with public IP mapping
	for i := 0; i < 3; i++ {
		key := fmt.Sprintf("aws_subnet.public[%d]", i)
		subnet := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, subnet, "Public subnet %d should exist", i)
		assert.Equal(t, true, subnet.AttributeValues["map_public_ip_on_launch"])
	}

	// Verify 3 private subnets
	for i := 0; i < 3; i++ {
		key := fmt.Sprintf("aws_subnet.private[%d]", i)
		subnet := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, subnet, "Private subnet %d should exist", i)
	}

	// Verify 3 isolated subnets
	for i := 0; i < 3; i++ {
		key := fmt.Sprintf("aws_subnet.isolated[%d]", i)
		subnet := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, subnet, "Isolated subnet %d should exist", i)
	}

	// Verify single NAT gateway (cost optimization for dev)
	natGw := plan.ResourcePlannedValuesMap["aws_nat_gateway.main[0]"]
	require.NotNil(t, natGw, "NAT Gateway should exist")

	// Verify only 1 NAT when single_nat_gateway=true
	natGw1 := plan.ResourcePlannedValuesMap["aws_nat_gateway.main[1]"]
	assert.Nil(t, natGw1, "Second NAT Gateway should NOT exist when single_nat_gateway=true")

	// Verify Internet Gateway
	igw := plan.ResourcePlannedValuesMap["aws_internet_gateway.main"]
	require.NotNil(t, igw, "Internet Gateway should exist")

	// Verify VPC Flow Logs are enabled
	flowLog := plan.ResourcePlannedValuesMap["aws_flow_log.main"]
	require.NotNil(t, flowLog, "VPC Flow Logs should be enabled")
	assert.Equal(t, "ALL", flowLog.AttributeValues["traffic_type"])

	// Verify all 5 security groups exist
	sgNames := []string{"alb", "eks_cluster", "eks_nodes", "rds", "redis"}
	for _, sg := range sgNames {
		key := fmt.Sprintf("aws_security_group.%s", sg)
		resource := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, resource, "Security group %s should exist", sg)
	}

	// Verify minimum resource count
	assert.GreaterOrEqual(t, len(plan.ResourcePlannedValuesMap), 30,
		"Networking module should create at least 30 resources")
}

func TestNetworkingModuleMultiNAT(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/networking",
		Vars: map[string]interface{}{
			"name_prefix":           "test-prod",
			"vpc_cidr":              "10.0.0.0/16",
			"availability_zones":    []string{"us-east-1a", "us-east-1b", "us-east-1c"},
			"public_subnet_cidrs":   []string{"10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"},
			"private_subnet_cidrs":  []string{"10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"},
			"isolated_subnet_cidrs": []string{"10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"},
			"single_nat_gateway":    false,
			"eks_cluster_name":      "test-prod-cluster",
		},
		PlanFilePath: "./networking-multi-nat.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify 3 NAT Gateways for production HA
	for i := 0; i < 3; i++ {
		key := fmt.Sprintf("aws_nat_gateway.main[%d]", i)
		natGw := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, natGw, "NAT Gateway %d should exist for multi-NAT config", i)
	}

	// Verify 3 EIPs
	for i := 0; i < 3; i++ {
		key := fmt.Sprintf("aws_eip.nat[%d]", i)
		eip := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, eip, "EIP %d should exist for multi-NAT config", i)
	}
}

func TestNetworkingSubnetTagging(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/networking",
		Vars: map[string]interface{}{
			"name_prefix":           "test-tags",
			"vpc_cidr":              "10.0.0.0/16",
			"availability_zones":    []string{"us-east-1a", "us-east-1b", "us-east-1c"},
			"public_subnet_cidrs":   []string{"10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"},
			"private_subnet_cidrs":  []string{"10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"},
			"isolated_subnet_cidrs": []string{"10.0.21.0/24", "10.0.22.0/24", "10.0.23.0/24"},
			"single_nat_gateway":    true,
			"eks_cluster_name":      "test-tags-cluster",
		},
		PlanFilePath: "./networking-tags.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Public subnets should have ELB tag for external load balancers
	publicSubnet := plan.ResourcePlannedValuesMap["aws_subnet.public[0]"]
	require.NotNil(t, publicSubnet)
	tags := publicSubnet.AttributeValues["tags"].(map[string]interface{})
	assert.Equal(t, "1", tags["kubernetes.io/role/elb"],
		"Public subnets must be tagged for external load balancers")
	assert.Equal(t, "shared", tags["kubernetes.io/cluster/test-tags-cluster"],
		"Public subnets must be tagged with EKS cluster name")

	// Private subnets should have internal-ELB tag
	privateSubnet := plan.ResourcePlannedValuesMap["aws_subnet.private[0]"]
	require.NotNil(t, privateSubnet)
	privateTags := privateSubnet.AttributeValues["tags"].(map[string]interface{})
	assert.Equal(t, "1", privateTags["kubernetes.io/role/internal-elb"],
		"Private subnets must be tagged for internal load balancers")
	assert.Equal(t, "shared", privateTags["kubernetes.io/cluster/test-tags-cluster"],
		"Private subnets must be tagged with EKS cluster name")
}
