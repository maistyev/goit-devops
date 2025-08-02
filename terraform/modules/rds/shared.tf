resource "random_password" "master" {
  count   = var.master_password == null ? 1 : 0
  length  = 16
  special = true
}

locals {
  master_password = var.master_password != null ? var.master_password : random_password.master[0].result
  
  db_engine = var.use_aurora ? (
    var.engine == "postgres" || var.engine == "aurora-postgresql" ? "aurora-postgresql" : 
    var.engine == "mysql" || var.engine == "aurora-mysql" ? "aurora-mysql" : 
    var.engine
  ) : (
    var.engine == "aurora-postgresql" ? "postgres" :
    var.engine == "aurora-mysql" ? "mysql" :
    var.engine
  )
  
  parameter_family = var.parameter_group_family != null ? var.parameter_group_family : (
    var.use_aurora ? (
      startswith(local.db_engine, "aurora-postgresql") ? "aurora-postgresql16" :
      startswith(local.db_engine, "aurora-mysql") ? "aurora-mysql8.0" :
      ""
    ) : (
      local.db_engine == "postgres" ? "postgres16" :
      local.db_engine == "mysql" ? "mysql8.0" :
      ""
    )
  )
  
  db_port = var.port != null ? var.port : (
    contains(["postgres", "aurora-postgresql"], local.db_engine) ? 5432 : 3306
  )
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.identifier}-subnet-group"
  description = "Subnet group for ${var.identifier}"
  subnet_ids  = var.subnet_ids

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-subnet-group"
    }
  )
}

resource "aws_security_group" "this" {
  name        = "${var.identifier}-sg"
  description = "Security group for ${var.identifier} database"
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-sg"
    }
  )
}

resource "aws_security_group_rule" "ingress_cidr" {
  count = length(var.allowed_cidr_blocks) > 0 ? 1 : 0

  type              = "ingress"
  from_port         = local.db_port
  to_port           = local.db_port
  protocol          = "tcp"
  cidr_blocks       = var.allowed_cidr_blocks
  security_group_id = aws_security_group.this.id
  description       = "Allow database access from specified CIDR blocks"
}

resource "aws_security_group_rule" "ingress_sg" {
  count = length(var.allowed_security_group_ids)

  type                     = "ingress"
  from_port                = local.db_port
  to_port                  = local.db_port
  protocol                 = "tcp"
  source_security_group_id = var.allowed_security_group_ids[count.index]
  security_group_id        = aws_security_group.this.id
  description              = "Allow database access from security group"
}

resource "aws_security_group_rule" "egress" {
  type              = "egress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  cidr_blocks       = ["0.0.0.0/0"]
  security_group_id = aws_security_group.this.id
  description       = "Allow all outbound traffic"
}

resource "aws_db_parameter_group" "this" {
  count = var.use_aurora ? 0 : 1

  name        = "${var.identifier}-pg"
  family      = local.parameter_family
  description = "Parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name  = parameter.key
      value = parameter.value
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-pg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_rds_cluster_parameter_group" "this" {
  count = var.use_aurora ? 1 : 0

  name        = "${var.identifier}-cluster-pg"
  family      = local.parameter_family
  description = "Cluster parameter group for ${var.identifier}"

  dynamic "parameter" {
    for_each = var.parameters
    content {
      name  = parameter.key
      value = parameter.value
    }
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-cluster-pg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_db_parameter_group" "aurora_instance" {
  count = var.use_aurora ? 1 : 0

  name        = "${var.identifier}-aurora-instance-pg"
  family      = local.parameter_family
  description = "Instance parameter group for ${var.identifier} Aurora instances"

  tags = merge(
    var.tags,
    {
      Name = "${var.identifier}-aurora-instance-pg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}

# IAM role for enhanced monitoring (if enabled)
resource "aws_iam_role" "enhanced_monitoring" {
  count = var.monitoring_interval > 0 && var.monitoring_role_arn == null ? 1 : 0

  name = "${var.identifier}-monitoring-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "monitoring.rds.amazonaws.com"
        }
      }
    ]
  })

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "enhanced_monitoring" {
  count = var.monitoring_interval > 0 && var.monitoring_role_arn == null ? 1 : 0

  role       = aws_iam_role.enhanced_monitoring[0].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}