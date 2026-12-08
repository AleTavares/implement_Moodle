# =============================================================================
# Módulo database — variáveis de entrada
#
# TODO: Ajuste db_name se o banco precisar de um nome diferente de "moodle".
# =============================================================================

variable "project_name" {
  type        = string
  description = "Prefixo aplicado ao nome dos recursos de banco de dados."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "IDs das duas subnets privadas (AZ-A e AZ-B) para o subnet group do RDS."
}

variable "rds_security_group_id" {
  type        = string
  description = "ID do Security Group do RDS (porta 5432 restrita ao SG da EC2)."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados PostgreSQL criado na instância RDS."
}

variable "db_username" {
  type        = string
  description = "Usuário administrador do banco de dados RDS."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do usuário administrador do banco de dados RDS."
  sensitive   = true
}
