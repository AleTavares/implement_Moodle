# =============================================================================
# Módulo database — RDS PostgreSQL 15
# =============================================================================

# -----------------------------------------------------------------------------
# Subnet group — agrupa as duas subnets privadas em AZs distintas
# A AWS exige ao menos 2 AZs no subnet group, mesmo em Single-AZ.
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "main" {
  name        = "${var.project_name}-db-subnet-group"
  subnet_ids  = var.private_subnet_ids
  description = "Subnet group do RDS com duas zonas de disponibilidade"

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -----------------------------------------------------------------------------
# Instância RDS PostgreSQL 15
# publicly_accessible = false: RDS fica sem IP público (rubrica Cat 5)
# storage_encrypted   = true:  criptografia em repouso
# skip_final_snapshot = true:  simplifica o destroy no Lab educacional
# -----------------------------------------------------------------------------
resource "aws_db_instance" "main" {
  identifier        = "${var.project_name}-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp2"

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password
  # Porta explícita — separada do host, facilita o split endpoint host:porta no compute
  port = 5432

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.sg_rds_id]

  publicly_accessible = false
  storage_encrypted   = true
  multi_az            = false

  # Simplifica limpeza no Lab — sem snapshot final ao destruir
  skip_final_snapshot = true
  deletion_protection = false

  tags = {
    Name = "${var.project_name}-db"
  }
}

# TODO: Após o apply, valide o RDS: psql -h <rds_host> -U moodle -d moodle -c "SELECT 1;" (a partir da EC2)
