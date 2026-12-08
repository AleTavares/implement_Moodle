# =============================================================================
# Módulo database — RDS PostgreSQL 15
#
# Recursos provisionados:
#   - aws_db_subnet_group  : agrupa as duas subnets privadas (AZ-A e AZ-B),
#                            requisito mínimo do RDS para alta disponibilidade.
#   - aws_db_instance      : PostgreSQL 15, db.t3.micro, 20 GB gp2,
#                            publicly_accessible = false (acesso só pela EC2).
#
# TODO: Para multi-AZ em produção, defina multi_az = true no aws_db_instance.
# =============================================================================

# -----------------------------------------------------------------------------
# Subnet group do RDS
# Exige ao menos 2 subnets em AZs distintas. As duas subnets privadas
# (us-east-1a e us-east-1b) criadas pelo módulo networking satisfazem isso.
# -----------------------------------------------------------------------------
resource "aws_db_subnet_group" "moodle" {
  name        = "${var.project_name}-db-subnet-group"
  description = "Subnet group do RDS Moodle - subnets privadas AZ-A e AZ-B."
  subnet_ids  = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group"
  }
}

# -----------------------------------------------------------------------------
# Instância RDS PostgreSQL 15
#
# Decisões de configuração:
#   - engine_version "15"     : compatível com o ambiente Docker local (postgres:15)
#   - instance_class micro    : menor classe disponível; minimiza custo no Lab
#   - allocated_storage 20    : mínimo aceito pelo provider AWS para PostgreSQL
#   - publicly_accessible false: RDS acessível apenas pela EC2 na mesma VPC
#   - skip_final_snapshot true: ambiente educacional; evita snapshot órfão ao destroy
#   - vpc_security_group_ids  : restringe acesso à porta 5432 ao SG da EC2
# -----------------------------------------------------------------------------
resource "aws_db_instance" "moodle" {
  identifier        = "${var.project_name}-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 20

  db_name  = var.db_name
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.moodle.name
  vpc_security_group_ids = [var.rds_security_group_id]

  publicly_accessible = false
  skip_final_snapshot = true

  tags = {
    Name = "${var.project_name}-db"
  }
}
