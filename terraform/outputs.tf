output "api_url" {
  description = "POST requests to this URL using AWS SigV4 authentication."
  value       = "${aws_apigatewayv2_api.chat.api_endpoint}/chat"
}

output "api_invoke_arn" {
  description = "Grant execute-api:Invoke on this ARN to approved client identities."
  value       = "${aws_apigatewayv2_api.chat.execution_arn}/*/POST/chat"
}

output "lambda_function_name" {
  value = aws_lambda_function.chat.function_name
}

output "bedrock_model_id" {
  value = var.bedrock_model_id
}

output "aws_region" {
  value = var.aws_region
}
