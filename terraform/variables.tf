variable "aws_region" {
  description = "AWS region containing the Bedrock model."
  type        = string
  default     = "us-east-1"
}

variable "github_actions_role_name" {
  description = "Name of the existing IAM role assumed by GitHub Actions through OIDC."
  type        = string
}

variable "model_id" {
  description = "Bedrock foundation model ID available in the selected region."
  type        = string
  default     = "amazon.nova-lite-v1:0"
}
