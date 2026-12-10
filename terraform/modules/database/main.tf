# =============================================================================
# Módulo Database — Recursos
# =============================================================================

# -----------------------------------------------------------------------------
# DB Subnet Group (exige 2 subnets em AZs distintas)
# -----------------------------------------------------------------------------

resource "aws_db_subnet_group" "main" {
  name       = "${var.environment}-db-subnets"
  subnet_ids = var.subnet_ids
  tags = {
    Name        = "${var.environment}-db-subnets"
    Environment = var.environment
  }
}

# -----------------------------------------------------------------------------
# RDS PostgreSQL 15 (publicly_accessible = false para segurança)
# -----------------------------------------------------------------------------

resource "aws_db_instance" "main" {
  identifier        = "${var.environment}-postgres"
  engine            = "postgres"
  engine_version    = "15.17"
  instance_class    = var.instance_class
  allocated_storage = var.allocated_storage
  storage_type      = "gp2"
  storage_encrypted = true

  db_name             = var.db_name
  username            = var.db_username
  password            = var.db_password
  skip_final_snapshot = true

  vpc_security_group_ids = [var.vpc_security_group_id]
  db_subnet_group_name   = aws_db_subnet_group.main.name

  publicly_accessible = false
  deletion_protection = false

  backup_retention_period = 0

  multi_az          = false
  apply_immediately = true

  tags = {
    Name        = "${var.environment}-moodle-rds"
    Environment = var.environment
  }
}
