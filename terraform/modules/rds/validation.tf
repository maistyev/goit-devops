# Validation rules for module inputs

# Validate engine compatibility with use_aurora
locals {
  # Check if engine is compatible with use_aurora setting
  engine_aurora_mismatch = (
    var.use_aurora && !contains(["aurora-postgresql", "aurora-mysql"], var.engine) &&
    !contains(["postgres", "mysql"], var.engine)
  ) || (
    !var.use_aurora && contains(["aurora-postgresql", "aurora-mysql"], var.engine)
  )
  
  # Validate subnet count (minimum 2 for DB subnet group)
  subnet_count_valid = length(var.subnet_ids) >= 2
  
  # Validate that at least one security rule is provided
  has_security_rules = length(var.allowed_cidr_blocks) > 0 || length(var.allowed_security_group_ids) > 0
}

# Engine validation
resource "null_resource" "validate_engine" {
  count = local.engine_aurora_mismatch ? 1 : 0

  provisioner "local-exec" {
    command = "echo 'ERROR: Engine ${var.engine} is not compatible with use_aurora=${var.use_aurora}' && exit 1"
  }
}

# Subnet validation
resource "null_resource" "validate_subnets" {
  count = local.subnet_count_valid ? 0 : 1

  provisioner "local-exec" {
    command = "echo 'ERROR: At least 2 subnets are required for DB subnet group' && exit 1"
  }
}

# Security validation warning (not error)
resource "null_resource" "warn_security" {
  count = local.has_security_rules ? 0 : 1

  provisioner "local-exec" {
    command = "echo 'WARNING: No security rules defined. Database will not be accessible.'"
  }
}

# Validate parameter group family
locals {
  # Map of valid parameter group families
  valid_families = {
    "postgres" = ["postgres13", "postgres14", "postgres15", "postgres16"]
    "mysql" = ["mysql5.7", "mysql8.0"]
    "aurora-postgresql" = ["aurora-postgresql13", "aurora-postgresql14", "aurora-postgresql15", "aurora-postgresql16"]
    "aurora-mysql" = ["aurora-mysql5.7", "aurora-mysql8.0"]
  }
  
  # Check if provided family is valid for the engine
  family_valid = var.parameter_group_family == null ? true : contains(
    lookup(local.valid_families, local.db_engine, []),
    var.parameter_group_family
  )
}

resource "null_resource" "validate_family" {
  count = local.family_valid ? 0 : 1

  provisioner "local-exec" {
    command = "echo 'ERROR: Parameter group family ${var.parameter_group_family} is not valid for engine ${local.db_engine}' && exit 1"
  }
}

# Validate storage configuration
resource "null_resource" "validate_storage" {
  count = var.max_allocated_storage < var.allocated_storage ? 1 : 0

  provisioner "local-exec" {
    command = "echo 'ERROR: max_allocated_storage (${var.max_allocated_storage}) must be >= allocated_storage (${var.allocated_storage})' && exit 1"
  }
}