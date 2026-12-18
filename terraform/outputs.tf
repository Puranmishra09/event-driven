output "bedrock_model_id" {
  description = "Foundation model ID used by the application."
  value       = var.model_id
}

output "bedrock_region" {
  description = "AWS region used by the application."
  value       = var.aws_region
}

output "bedrock_policy_name" {
  description = "Inline policy added to the existing GitHub Actions role."
  value       = aws_iam_role_policy.bedrock_invoke.name
}
