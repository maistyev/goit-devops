# Aurora Cluster (created when use_aurora = true)
resource "aws_rds_cluster" "this" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier = var.identifier
  engine             = local.db_engine
  engine_version     = var.engine_version
  database_name      = var.database_name
  master_username    = var.master_username
  master_password    = local.master_password
  port               = local.db_port

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.this.id]

  backup_retention_period = var.backup_retention_period
  preferred_backup_window = var.backup_window
  preferred_maintenance_window = var.maintenance_window

  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.final_snapshot_identifier

  storage_encrypted = var.storage_encrypted
  kms_key_id        = var.kms_key_id

  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.this[0].name

  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports

  deletion_protection = var.deletion_protection
  apply_immediately   = false

  tags = merge(
    var.tags,
    {
      Name = var.identifier
      Type = "Aurora Cluster"
    }
  )

  lifecycle {
    ignore_changes = [master_password]
  }

  depends_on = [
    aws_db_subnet_group.this,
    aws_rds_cluster_parameter_group.this
  ]
}

resource "aws_rds_cluster_instance" "this" {
  count = var.use_aurora ? var.aurora_cluster_instances : 0

  identifier         = "${var.identifier}-${count.index + 1}"
  cluster_identifier = aws_rds_cluster.this[0].id
  engine             = aws_rds_cluster.this[0].engine
  engine_version     = aws_rds_cluster.this[0].engine_version
  instance_class     = var.aurora_instance_class

  performance_insights_enabled          = var.performance_insights_enabled
  performance_insights_retention_period = var.performance_insights_enabled ? var.performance_insights_retention_period : null

  monitoring_interval = var.monitoring_interval
  monitoring_role_arn = var.monitoring_interval > 0 ? (
    var.monitoring_role_arn != null ? var.monitoring_role_arn : aws_iam_role.enhanced_monitoring[0].arn
  ) : null

  db_parameter_group_name = aws_db_parameter_group.aurora_instance[0].name

  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  publicly_accessible        = false
  apply_immediately          = false

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-${count.index + 1}"
      Type = "Aurora Instance"
      Role = count.index == 0 ? "Writer" : "Reader"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}