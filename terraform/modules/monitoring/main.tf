data "aws_region" "current" {}

resource "aws_cloudwatch_metric_alarm" "inventory_dlq" {
  alarm_name          = "${var.name}-inventory-dlq-not-empty"
  alarm_description   = "Messages are waiting in the inventory dead-letter queue."
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = var.inventory_dlq_name
  }
}

resource "aws_cloudwatch_metric_alarm" "notification_dlq" {
  alarm_name          = "${var.name}-notification-dlq-not-empty"
  alarm_description   = "Messages are waiting in the notification dead-letter queue."
  namespace           = "AWS/SQS"
  metric_name         = "ApproximateNumberOfMessagesVisible"
  statistic           = "Maximum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"

  dimensions = {
    QueueName = var.notification_dlq_name
  }
}
