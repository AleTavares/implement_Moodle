# =============================================================================
# modules/database/variables.tf — Variáveis do módulo de banco de dados
# =============================================================================

# TODO: Considere adicionar variáveis para controlar o tamanho do storage,
# a classe da instância RDS e a versão do engine PostgreSQL para facilitar
# upgrades futuros sem alterar o código do módulo.

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nas tags dos recursos."
  type        = string
}

variable "private_subnet_ids" {
  description = "Lista de IDs das subnets privadas onde o RDS será criado."
  type        = list(string)
}

variable "sg_rds_id" {
  description = "ID do Security Group a ser associado à instância RDS."
  type        = string
}

variable "db_username" {
  description = "Nome de usuário master do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Nome do banco de dados a ser criado na instância RDS."
  type        = string
  default     = "moodle"
}
