output "alarm_names" {
  value = [
    aws_cloudwatch_metric_alarm.inventory_dlq.alarm_name,
    aws_cloudwatch_metric_alarm.notification_dlq.alarm_name
  ]
}
