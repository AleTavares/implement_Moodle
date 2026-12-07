# TODO: em produção, habilitar Multi-AZ (multi_az = true) para alta disponibilidade,
# ativar encryption_at_rest via storage_encrypted = true e configurar backup automático
# com backup_retention_period >= 7 dias.

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

resource "aws_db_instance" "moodle" {
  identifier        = "${var.project_name}-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp2"

  publicly_accessible = false
  multi_az            = false
  skip_final_snapshot = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.rds_security_group_id]

  username = var.db_username
  password = var.db_password
  db_name  = var.db_name

  tags = {
    Name = "${var.project_name}-db"
  }
}
