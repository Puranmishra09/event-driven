output "inventory_queue_arn" {
  value = aws_sqs_queue.inventory.arn
}

output "inventory_queue_url" {
  value = aws_sqs_queue.inventory.url
}

output "notification_queue_arn" {
  value = aws_sqs_queue.notification.arn
}

output "notification_queue_url" {
  value = aws_sqs_queue.notification.url
}

output "inventory_dlq_name" {
  value = aws_sqs_queue.inventory_dlq.name
}

output "notification_dlq_name" {
  value = aws_sqs_queue.notification_dlq.name
}
