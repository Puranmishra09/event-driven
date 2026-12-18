variable "aws_region" {
  description = "Single AWS region. Free account plans do not support multi-Region or cross-Region features."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix for resources created by this project."
  type        = string
  default     = "bedrock-serverless-api"
  validation {
    condition     = can(regex("^[a-z0-9-]{3,30}$", var.project_name))
    error_message = "Use 3-30 lowercase letters, numbers, or hyphens."
  }
}

variable "bedrock_model_id" {
  description = "In-region Bedrock foundation model ID."
  type        = string
  default     = "amazon.nova-lite-v1:0"
}

variable "lambda_timeout" {
  description = "Maximum Lambda execution time in seconds."
  type        = number
  default     = 28
}

variable "lambda_reserved_concurrency" {
  description = "Small concurrency ceiling to limit unexpected invocation volume."
  type        = number
  default     = 2
}

variable "log_retention_days" {
  description = "CloudWatch log retention."
  type        = number
  default     = 7
}
