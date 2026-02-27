package test

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/stretchr/testify/assert"
)

// TestTerraformModulesExist verifies all expected modules are present
// with the required files (main.tf, variables.tf, outputs.tf).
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
		module := module // capture range variable
		t.Run(module, func(t *testing.T) {
			t.Parallel()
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
		})
	}
}

// TestEnvironmentFilesExist verifies all environment tfvars are present.
func TestEnvironmentFilesExist(t *testing.T) {
	t.Parallel()

	envs := []string{"dev", "staging", "prod"}

	for _, env := range envs {
		env := env
		t.Run(env, func(t *testing.T) {
			t.Parallel()
			envFile := filepath.Join("..", "..", "terraform", "environments", env+".tfvars")
			_, err := os.Stat(envFile)
			assert.NoError(t, err, "Environment file %s.tfvars should exist", env)
		})
	}
}

// TestRootModuleFilesExist verifies the root Terraform module has all required files.
func TestRootModuleFilesExist(t *testing.T) {
	t.Parallel()

	rootFiles := []string{
		"main.tf",
		"variables.tf",
		"outputs.tf",
		"locals.tf",
		"provider.tf",
		"versions.tf",
		"backend.tf",
	}

	for _, file := range rootFiles {
		file := file
		t.Run(file, func(t *testing.T) {
			t.Parallel()
			filePath := filepath.Join("..", "..", "terraform", file)
			_, err := os.Stat(filePath)
			assert.NoError(t, err, "Root module should have %s", file)
		})
	}
}
