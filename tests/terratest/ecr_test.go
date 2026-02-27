package test

import (
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestECRModule(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/ecr",
		Vars: map[string]interface{}{
			"name_prefix":  "test-infra",
			"repositories": []string{"sample-app"},
		},
		PlanFilePath: "./ecr.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify ECR repository exists
	repo := plan.ResourcePlannedValuesMap["aws_ecr_repository.main[\"sample-app\"]"]
	require.NotNil(t, repo, "ECR repository for sample-app should exist")

	// Verify immutable tags (security best practice)
	assert.Equal(t, "IMMUTABLE", repo.AttributeValues["image_tag_mutability"],
		"Image tags should be immutable to prevent overwriting")

	// Verify repository naming convention
	assert.Equal(t, "test-infra/sample-app", repo.AttributeValues["name"],
		"Repository name should follow name_prefix/repo_name convention")

	// Verify scan on push is enabled
	scanConfig := repo.AttributeValues["image_scanning_configuration"].([]interface{})
	scanMap := scanConfig[0].(map[string]interface{})
	assert.Equal(t, true, scanMap["scan_on_push"],
		"Image scanning on push should be enabled")

	// Verify lifecycle policy exists
	lifecycle := plan.ResourcePlannedValuesMap["aws_ecr_lifecycle_policy.main[\"sample-app\"]"]
	require.NotNil(t, lifecycle, "ECR lifecycle policy should exist")
}

func TestECRModuleMultipleRepos(t *testing.T) {
	t.Parallel()

	terraformOptions := terraform.WithDefaultRetryableErrors(t, &terraform.Options{
		TerraformDir: "../../terraform/modules/ecr",
		Vars: map[string]interface{}{
			"name_prefix":  "test-infra",
			"repositories": []string{"frontend", "backend", "worker"},
		},
		PlanFilePath: "./ecr-multi.tfplan",
	})

	plan := terraform.InitAndPlanAndShowWithStruct(t, terraformOptions)

	// Verify all 3 repos are created
	repos := []string{"frontend", "backend", "worker"}
	for _, repoName := range repos {
		key := "aws_ecr_repository.main[\"" + repoName + "\"]"
		repo := plan.ResourcePlannedValuesMap[key]
		require.NotNil(t, repo, "ECR repository for %s should exist", repoName)
		assert.Equal(t, "test-infra/"+repoName, repo.AttributeValues["name"])
	}

	// 3 repos + 3 lifecycle policies = 6 resources minimum
	assert.GreaterOrEqual(t, len(plan.ResourcePlannedValuesMap), 6,
		"ECR module with 3 repos should create at least 6 resources")
}
