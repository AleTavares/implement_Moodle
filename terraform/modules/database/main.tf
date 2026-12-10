# =============================================================================
# modules/database/main.tf — Instância RDS PostgreSQL e subnet group
# =============================================================================

# TODO: Habilite backup automático (backup_retention_period > 0) e considere
# configurar multi_az = true em ambientes de produção para alta disponibilidade.

# ---------------------------------------------------------------------------
# DB Subnet Group
# ---------------------------------------------------------------------------

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name    = "${var.project_name}-db-subnet-group"
    Project = var.project_name
  }
}

# ---------------------------------------------------------------------------
# RDS Instance — PostgreSQL 15
# ---------------------------------------------------------------------------

resource "aws_db_instance" "main" {
  identifier        = "${var.project_name}-rds"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 20

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.sg_rds_id]

  publicly_accessible = false
  skip_final_snapshot = true

  tags = {
    Name    = "${var.project_name}-rds"
    Project = var.project_name
  }
}
