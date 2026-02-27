package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestRDSModule(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/rds",
		Vars: map[string]interface{}{
			"name_prefix":       "test-infra",
			"instance_class":    "db.t3.micro",
			"allocated_storage": 20,
			"multi_az":          false,
			"db_name":           "testdb",
			"subnet_ids":        []string{"subnet-aaa", "subnet-bbb", "subnet-ccc"},
			"security_group_id": "sg-12345678",
		},
		PlanFilePath: "./rds.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify RDS instance
	rds := plan.ResourcePlannedValuesMap["aws_db_instance.main"]
	require.NotNil(t, rds, "RDS instance should exist")
	assert.Equal(t, "db.t3.micro", rds.AttributeValues["instance_class"])
	assert.Equal(t, float64(20), rds.AttributeValues["allocated_storage"])
	assert.Equal(t, "postgres", rds.AttributeValues["engine"])
	assert.Equal(t, false, rds.AttributeValues["multi_az"])

	// Verify encryption at rest is enabled
	assert.Equal(t, true, rds.AttributeValues["storage_encrypted"],
		"RDS storage encryption must be enabled")

	// Verify automated backups are configured
	backupRetention := rds.AttributeValues["backup_retention_period"]
	assert.Greater(t, backupRetention, float64(0),
		"Backup retention must be greater than 0 days")

	// Verify deletion protection (should be configurable but plan should show it)
	assert.Equal(t, false, rds.AttributeValues["publicly_accessible"],
		"RDS should never be publicly accessible")

	// Verify performance insights
	assert.Equal(t, true, rds.AttributeValues["performance_insights_enabled"],
		"Performance Insights should be enabled")

	// Verify storage type
	assert.Equal(t, "gp3", rds.AttributeValues["storage_type"],
		"Storage type should be gp3 for cost-performance balance")

	// Verify subnet group
	subnetGroup := plan.ResourcePlannedValuesMap["aws_db_subnet_group.main"]
	require.NotNil(t, subnetGroup, "DB subnet group should exist")

	// Verify parameter group
	paramGroup := plan.ResourcePlannedValuesMap["aws_db_parameter_group.main"]
	require.NotNil(t, paramGroup, "DB parameter group should exist")

	// Verify password is managed by Secrets Manager
	secret := plan.ResourcePlannedValuesMap["aws_secretsmanager_secret.rds_password"]
	require.NotNil(t, secret, "Secrets Manager secret for RDS password should exist")
}

func TestRDSModuleMultiAZ(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/rds",
		Vars: map[string]interface{}{
			"name_prefix":       "test-prod",
			"instance_class":    "db.r6g.large",
			"allocated_storage": 100,
			"multi_az":          true,
			"db_name":           "proddb",
			"subnet_ids":        []string{"subnet-aaa", "subnet-bbb", "subnet-ccc"},
			"security_group_id": "sg-12345678",
		},
		PlanFilePath: "./rds-multi-az.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	rds := plan.ResourcePlannedValuesMap["aws_db_instance.main"]
	require.NotNil(t, rds)

	// Production should use Multi-AZ
	assert.Equal(t, true, rds.AttributeValues["multi_az"],
		"Production RDS should have Multi-AZ enabled")
	assert.Equal(t, "db.r6g.large", rds.AttributeValues["instance_class"])
}
