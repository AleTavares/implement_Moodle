# Módulo database: RDS PostgreSQL 15 em subnets privadas (sem acesso público)
# TODO: Em produção, habilitar multi_az, backups com retenção maior e deletion_protection

resource "aws_db_subnet_group" "moodle" {
  name       = "${var.project_name}-db-subnets"
  subnet_ids = var.private_subnet_ids # 2 AZs (exigência do RDS)

  tags = { Name = "${var.project_name}-db-subnets" }
}

resource "aws_db_instance" "moodle" {
  identifier     = "${var.project_name}-db"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp2"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password
  port     = 5432

  db_subnet_group_name   = aws_db_subnet_group.moodle.name
  vpc_security_group_ids = [var.rds_security_group]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = 1
  skip_final_snapshot     = true # Learn Lab: permite destroy sem snapshot
  apply_immediately       = true

  tags = { Name = "${var.project_name}-db" }
}
