terraform {
  required_version = ">= 1.10.0"

  backend "s3" {
    key          = "bedrock-serverless-api/terraform.tfstate"
    encrypt      = true
    use_lockfile = true
  }
}
