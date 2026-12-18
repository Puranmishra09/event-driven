terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.7"
    }
  }

  # Partial S3 backend configuration. The bucket is created separately
  # by bootstrap/ so the backend exists before terraform init.
  backend "s3" {
    key          = "bedrock-serverless-api/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
