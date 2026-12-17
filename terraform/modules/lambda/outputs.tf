output "orders_lambda_arn" {
  value = aws_lambda_function.orders.arn
}

output "orders_lambda_invoke_arn" {
  value = aws_lambda_function.orders.invoke_arn
}
