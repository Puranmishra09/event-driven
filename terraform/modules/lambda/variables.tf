variable "name" { type = string }
variable "execution_role_arns" { type = map(string) }
variable "orders_table_name" { type = string }
variable "event_bus_name" { type = string }
variable "inventory_queue_arn" { type = string }
variable "notification_queue_arn" { type = string }

variable "orders_source_dir" {
  type    = string
  default = "${path.root}/../application/orders"
}
variable "inventory_source_dir" {
  type    = string
  default = "${path.root}/../application/inventory"
}
variable "notifications_source_dir" {
  type    = string
  default = "${path.root}/../application/notifications"
}
