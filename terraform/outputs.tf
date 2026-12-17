output "api_endpoint" {
  description = "Base URL for the order API."
  value       = module.api_gateway.api_endpoint
}

output "orders_table_name" {
  value = module.dynamodb.table_name
}

output "event_bus_name" {
  value = module.eventbridge.event_bus_name
}
