output "db_subnet_group_name" {
  description = "The name of the DB subnet group"
  value       = aws_db_subnet_group.this.name
}

output "security_group_id" {
  description = "The ID of the security group"
  value       = aws_security_group.this.id
}

output "parameter_group_name" {
  description = "The name of the parameter group"
  value = var.use_aurora ? (
    length(aws_rds_cluster_parameter_group.this) > 0 ? aws_rds_cluster_parameter_group.this[0].name : null
  ) : (
    length(aws_db_parameter_group.this) > 0 ? aws_db_parameter_group.this[0].name : null
  )
}

# RDS Instance outputs (when use_aurora = false)
output "db_instance_id" {
  description = "The RDS instance ID"
  value       = var.use_aurora ? null : aws_db_instance.this[0].id
}

output "db_instance_arn" {
  description = "The ARN of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.this[0].arn
}

output "db_instance_endpoint" {
  description = "The connection endpoint for the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.this[0].endpoint
}

output "db_instance_address" {
  description = "The address of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.this[0].address
}

output "db_instance_port" {
  description = "The database port"
  value       = var.use_aurora ? null : aws_db_instance.this[0].port
}

output "db_instance_status" {
  description = "The RDS instance status"
  value       = var.use_aurora ? null : aws_db_instance.this[0].status
}

output "db_instance_availability_zone" {
  description = "The availability zone of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.this[0].availability_zone
}

# Aurora Cluster outputs (when use_aurora = true)
output "aurora_cluster_id" {
  description = "The Aurora cluster ID"
  value       = var.use_aurora ? aws_rds_cluster.this[0].id : null
}

output "aurora_cluster_arn" {
  description = "The ARN of the Aurora cluster"
  value       = var.use_aurora ? aws_rds_cluster.this[0].arn : null
}

output "aurora_cluster_endpoint" {
  description = "The cluster endpoint (writer)"
  value       = var.use_aurora ? aws_rds_cluster.this[0].endpoint : null
}

output "aurora_cluster_reader_endpoint" {
  description = "The cluster reader endpoint"
  value       = var.use_aurora ? aws_rds_cluster.this[0].reader_endpoint : null
}

output "aurora_cluster_port" {
  description = "The Aurora cluster port"
  value       = var.use_aurora ? aws_rds_cluster.this[0].port : null
}

output "aurora_cluster_members" {
  description = "List of Aurora cluster members"
  value       = var.use_aurora ? aws_rds_cluster.this[0].cluster_members : null
}

output "aurora_instance_endpoints" {
  description = "Map of Aurora instance endpoints"
  value = var.use_aurora ? {
    for instance in aws_rds_cluster_instance.this :
    instance.identifier => instance.endpoint
  } : null
}

# General outputs
output "database_name" {
  description = "The name of the database"
  value       = var.database_name
}

output "master_username" {
  description = "The master username for the database"
  value       = var.master_username
}

output "master_password" {
  description = "The master password for the database"
  value       = local.master_password
  sensitive   = true
}

output "endpoint" {
  description = "The primary endpoint for the database (works for both RDS and Aurora)"
  value = var.use_aurora ? (
    length(aws_rds_cluster.this) > 0 ? aws_rds_cluster.this[0].endpoint : null
  ) : (
    length(aws_db_instance.this) > 0 ? aws_db_instance.this[0].endpoint : null
  )
}

output "reader_endpoint" {
  description = "The reader endpoint (only for Aurora)"
  value = var.use_aurora ? (
    length(aws_rds_cluster.this) > 0 ? aws_rds_cluster.this[0].reader_endpoint : null
  ) : null
}

output "port" {
  description = "The database port"
  value       = local.db_port
}

output "engine" {
  description = "The database engine"
  value       = local.db_engine
}

output "engine_version" {
  description = "The running version of the database"
  value = var.use_aurora ? (
    length(aws_rds_cluster.this) > 0 ? aws_rds_cluster.this[0].engine_version_actual : null
  ) : (
    length(aws_db_instance.this) > 0 ? aws_db_instance.this[0].engine_version_actual : null
  )
}