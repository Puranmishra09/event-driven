output "execution_role_arns" {
  value = {
    orders        = aws_iam_role.orders.arn
    inventory     = aws_iam_role.inventory.arn
    notifications = aws_iam_role.notifications.arn
  }
}
