# =============================================================================
# Módulo Database — Variáveis de Entrada
# =============================================================================

variable "environment" {
  description = "Nome do ambiente"
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados"
  type        = string
}

variable "db_username" {
  description = "Usuário do banco de dados"
  type        = string
}

variable "db_password" {
  description = "Senha do banco de dados"
  type        = string
  sensitive   = true
}

variable "instance_class" {
  description = "Classe da instância RDS (ex: db.t3.micro)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento em GB"
  type        = number
  default     = 20
}

variable "vpc_security_group_id" {
  description = "ID do security group para RDS"
  type        = string
}

variable "subnet_ids" {
  description = "Lista de IDs das subnets privadas (2 AZs)"
  type        = list(string)
}
