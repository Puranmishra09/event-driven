variable "aws_region" {
  description = "AWS region for the application."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix used for resource names."
  type        = string
  default     = "event-driven"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}

variable "orders_table_name" {
  description = "DynamoDB table name."
  type        = string
  default     = "event-driven-orders"
}
