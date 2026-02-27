terraform {
  backend "s3" {
    bucket         = "cloud-infra-iac-tfstate"
    key            = "terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "cloud-infra-iac-tflock"
    encrypt        = true
  }
}
