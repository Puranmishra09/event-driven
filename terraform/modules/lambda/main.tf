data "archive_file" "orders" {
  type        = "zip"
  source_dir  = var.orders_source_dir
  output_path = "${path.module}/orders.zip"
}

data "archive_file" "inventory" {
  type        = "zip"
  source_dir  = var.inventory_source_dir
  output_path = "${path.module}/inventory.zip"
}

data "archive_file" "notifications" {
  type        = "zip"
  source_dir  = var.notifications_source_dir
  output_path = "${path.module}/notifications.zip"
}

resource "aws_cloudwatch_log_group" "orders" {
  name              = "/aws/lambda/${var.name}-orders"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "inventory" {
  name              = "/aws/lambda/${var.name}-inventory"
  retention_in_days = 14
}

resource "aws_cloudwatch_log_group" "notifications" {
  name              = "/aws/lambda/${var.name}-notifications"
  retention_in_days = 14
}

resource "aws_lambda_function" "orders" {
  function_name    = "${var.name}-orders"
  role             = var.execution_role_arns.orders
  handler          = "handler.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.orders.output_path
  source_code_hash = data.archive_file.orders.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      ORDERS_TABLE   = var.orders_table_name
      EVENT_BUS_NAME = var.event_bus_name
    }
  }

  depends_on = [aws_cloudwatch_log_group.orders]
}

resource "aws_lambda_function" "inventory" {
  function_name    = "${var.name}-inventory"
  role             = var.execution_role_arns.inventory
  handler          = "handler.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.inventory.output_path
  source_code_hash = data.archive_file.inventory.output_base64sha256
  timeout          = 30

  depends_on = [aws_cloudwatch_log_group.inventory]
}

resource "aws_lambda_function" "notifications" {
  function_name    = "${var.name}-notifications"
  role             = var.execution_role_arns.notifications
  handler          = "handler.handler"
  runtime          = "python3.12"
  filename         = data.archive_file.notifications.output_path
  source_code_hash = data.archive_file.notifications.output_base64sha256
  timeout          = 30

  depends_on = [aws_cloudwatch_log_group.notifications]
}

resource "aws_lambda_event_source_mapping" "inventory" {
  event_source_arn = var.inventory_queue_arn
  function_name    = aws_lambda_function.inventory.arn
  batch_size       = 10
  enabled          = true
}

resource "aws_lambda_event_source_mapping" "notifications" {
  event_source_arn = var.notification_queue_arn
  function_name    = aws_lambda_function.notifications.arn
  batch_size       = 10
  enabled          = true
}
