variable "project_name" {
  description = "Prefixo dos nomes e tags."
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas (2 AZs) do DB subnet group."
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "SG do RDS."
  type        = string
}

variable "db_name" {
  description = "Nome do banco."
  type        = string
}

variable "db_username" {
  description = "Usuário master."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master."
  type        = string
  sensitive   = true
}
