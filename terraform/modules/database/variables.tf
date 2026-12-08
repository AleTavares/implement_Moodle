# TODO: Ajuste backup_retention_period (atualmente 1 dia) para produção (mínimo 7 dias)

variable "vpc_id" {
  type        = string
  description = "ID da VPC onde o RDS sera criado"
}

variable "private_subnet_az1_id" {
  type        = string
  description = "ID da subnet privada AZ-A para o subnet group do RDS"
}

variable "private_subnet_az2_id" {
  type        = string
  description = "ID da subnet privada AZ-B para o subnet group do RDS (exigido pelo aws_db_subnet_group)"
}

variable "security_group_id" {
  type        = string
  description = "ID do Security Group do RDS"
}

variable "db_identifier" {
  type        = string
  description = "Identificador unico da instancia RDS"
  default     = "moodle-db"
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados"
}

variable "db_username" {
  type        = string
  description = "Usuario do banco de dados"
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do banco de dados"
  sensitive   = true
}
