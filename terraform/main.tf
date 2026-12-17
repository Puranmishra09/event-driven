locals {
  name = "${var.project_name}-${var.environment}"
}

module "dynamodb" {
  source     = "./modules/dynamodb"
  table_name = var.orders_table_name
}

module "sqs" {
  source = "./modules/sqs"
  name   = local.name
}

module "eventbridge" {
  source                  = "./modules/eventbridge"
  name                    = local.name
  inventory_queue_arn     = module.sqs.inventory_queue_arn
  notification_queue_arn  = module.sqs.notification_queue_arn
  inventory_queue_url     = module.sqs.inventory_queue_url
  notification_queue_url  = module.sqs.notification_queue_url
}

module "iam" {
  source                  = "./modules/iam"
  name                    = local.name
  table_arn               = module.dynamodb.table_arn
  event_bus_arn           = module.eventbridge.event_bus_arn
  inventory_queue_arn     = module.sqs.inventory_queue_arn
  notification_queue_arn  = module.sqs.notification_queue_arn
}

module "lambda" {
  source                  = "./modules/lambda"
  orders_source_dir        = "${path.root}/../application/orders"
  inventory_source_dir     = "${path.root}/../application/inventory"
  notifications_source_dir = "${path.root}/../application/notifications"
  name                    = local.name
  execution_role_arns     = module.iam.execution_role_arns
  orders_table_name       = module.dynamodb.table_name
  event_bus_name          = module.eventbridge.event_bus_name
  inventory_queue_arn     = module.sqs.inventory_queue_arn
  notification_queue_arn  = module.sqs.notification_queue_arn
}

module "api_gateway" {
  source                  = "./modules/api_gateway"
  name                    = local.name
  orders_lambda_arn       = module.lambda.orders_lambda_arn
  orders_lambda_invoke_arn = module.lambda.orders_lambda_invoke_arn
}

module "monitoring" {
  source                  = "./modules/monitoring"
  name                    = local.name
  inventory_dlq_name      = module.sqs.inventory_dlq_name
  notification_dlq_name   = module.sqs.notification_dlq_name
}
