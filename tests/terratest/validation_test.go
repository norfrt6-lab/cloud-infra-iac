package test

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
)

// TestTerraformValidate runs terraform validate on the root module
// to catch syntax errors, invalid references, and missing variables.
func TestTerraformValidate(t *testing.T) {
	t.Parallel()

	terraformDir := "../../terraform"

	terraformOptions := &terraform.Options{
		TerraformDir: terraformDir,
		// Use dev.tfvars for validation
		VarFiles: []string{"environments/dev.tfvars"},
	}

	// Init with backend disabled (no real S3 bucket needed)
	initCode := terraform.InitE(t, &terraform.Options{
		TerraformDir: terraformDir,
		BackendConfig: map[string]interface{}{
			"skip": true,
		},
	})
	if initCode != nil {
		// Try init without backend
		terraform.Init(t, &terraform.Options{
			TerraformDir:          terraformDir,
			NoColor:               true,
			ReconfigureBackendOnInit: true,
		})
	}

	// Validate
	code := terraform.ValidateE(t, terraformOptions)
	assert.NoError(t, code, "Terraform validation should pass")
}

// TestTerraformModulesExist verifies all expected modules are present.
func TestTerraformModulesExist(t *testing.T) {
	t.Parallel()

	expectedModules := []string{
		"networking",
		"eks",
		"rds",
		"elasticache",
		"s3",
		"ecr",
		"iam",
		"monitoring",
	}

	for _, module := range expectedModules {
		modulePath := filepath.Join("..", "..", "terraform", "modules", module)
		_, err := os.Stat(modulePath)
		assert.NoError(t, err, "Module directory %s should exist", module)

		// Verify each module has required files
		requiredFiles := []string{"main.tf", "variables.tf", "outputs.tf"}
		for _, file := range requiredFiles {
			filePath := filepath.Join(modulePath, file)
			_, err := os.Stat(filePath)
			assert.NoError(t, err, "Module %s should have %s", module, file)
		}
	}
}

// TestEnvironmentFilesExist verifies all environment tfvars are present.
func TestEnvironmentFilesExist(t *testing.T) {
	t.Parallel()

	envs := []string{"dev", "staging", "prod"}

	for _, env := range envs {
		envFile := filepath.Join("..", "..", "terraform", "environments", env+".tfvars")
		_, err := os.Stat(envFile)
		assert.NoError(t, err, "Environment file %s.tfvars should exist", env)
	}
}
