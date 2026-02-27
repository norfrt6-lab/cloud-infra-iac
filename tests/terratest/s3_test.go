package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestS3Module(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/s3",
		Vars: map[string]interface{}{
			"name_prefix": "test-infra",
			"environment": "test",
		},
		PlanFilePath: "./s3.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify assets bucket exists with correct naming
	assetsBucket := plan.ResourcePlannedValuesMap["aws_s3_bucket.assets"]
	require.NotNil(t, assetsBucket, "Assets bucket should exist")
	assert.Equal(t, "test-infra-assets", assetsBucket.AttributeValues["bucket"])

	// Verify backups bucket exists with correct naming
	backupsBucket := plan.ResourcePlannedValuesMap["aws_s3_bucket.backups"]
	require.NotNil(t, backupsBucket, "Backups bucket should exist")
	assert.Equal(t, "test-infra-backups", backupsBucket.AttributeValues["bucket"])

	// Verify versioning is enabled on both buckets
	assetsVersioning := plan.ResourcePlannedValuesMap["aws_s3_bucket_versioning.assets"]
	require.NotNil(t, assetsVersioning, "Assets versioning should be configured")

	backupsVersioning := plan.ResourcePlannedValuesMap["aws_s3_bucket_versioning.backups"]
	require.NotNil(t, backupsVersioning, "Backups versioning should be configured")

	// Verify encryption is configured on both buckets
	assetsEncryption := plan.ResourcePlannedValuesMap["aws_s3_bucket_server_side_encryption_configuration.assets"]
	require.NotNil(t, assetsEncryption, "Assets encryption should be configured")

	backupsEncryption := plan.ResourcePlannedValuesMap["aws_s3_bucket_server_side_encryption_configuration.backups"]
	require.NotNil(t, backupsEncryption, "Backups encryption should be configured")

	// Verify public access is blocked on both buckets
	assetsPublicBlock := plan.ResourcePlannedValuesMap["aws_s3_bucket_public_access_block.assets"]
	require.NotNil(t, assetsPublicBlock, "Assets public access block should exist")
	assert.Equal(t, true, assetsPublicBlock.AttributeValues["block_public_acls"])
	assert.Equal(t, true, assetsPublicBlock.AttributeValues["block_public_policy"])
	assert.Equal(t, true, assetsPublicBlock.AttributeValues["ignore_public_acls"])
	assert.Equal(t, true, assetsPublicBlock.AttributeValues["restrict_public_buckets"])

	backupsPublicBlock := plan.ResourcePlannedValuesMap["aws_s3_bucket_public_access_block.backups"]
	require.NotNil(t, backupsPublicBlock, "Backups public access block should exist")
	assert.Equal(t, true, backupsPublicBlock.AttributeValues["block_public_acls"])
	assert.Equal(t, true, backupsPublicBlock.AttributeValues["block_public_policy"])
	assert.Equal(t, true, backupsPublicBlock.AttributeValues["ignore_public_acls"])
	assert.Equal(t, true, backupsPublicBlock.AttributeValues["restrict_public_buckets"])

	// Verify lifecycle policies exist
	assetsLifecycle := plan.ResourcePlannedValuesMap["aws_s3_bucket_lifecycle_configuration.assets"]
	require.NotNil(t, assetsLifecycle, "Assets lifecycle configuration should exist")

	backupsLifecycle := plan.ResourcePlannedValuesMap["aws_s3_bucket_lifecycle_configuration.backups"]
	require.NotNil(t, backupsLifecycle, "Backups lifecycle configuration should exist")

	// Verify minimum resource count: 2 buckets + 2 versioning + 2 encryption +
	// 2 public access blocks + 2 lifecycle = 10 baseline
	assert.GreaterOrEqual(t, len(plan.ResourcePlannedValuesMap), 10,
		"S3 module should create at least 10 resources")
}
