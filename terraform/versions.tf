terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # The S3 bucket must exist before terraform init.
  backend "s3" {
    key          = "bedrock-learning/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
