variable "project_name" {
  description = "Nome do projeto usado como prefixo nos recursos."
  type        = string
  default     = "moodle"
}

variable "environment" {
  description = "Ambiente de implantação (ex.: dev, prod)."
  type        = string
  default     = "dev"
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas (duas AZs) vindos do módulo networking."
  type        = list(string)
}

variable "rds_security_group_id" {
  description = "ID do security group do RDS (módulo networking)."
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados PostgreSQL."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do PostgreSQL."
  type        = string
  default     = "moodle_admin"
}

variable "db_password" {
  description = "Senha master do PostgreSQL. Forneca via variavel sensivel; nunca hardcode."
  type        = string
  sensitive   = true

  # TODO: forneca a senha via TF_VAR_db_password ou terraform.tfvars ignorado pelo git.
  validation {
    condition     = length(var.db_password) >= 8
    error_message = "A senha do RDS deve ter pelo menos 8 caracteres."
  }
}

variable "allocated_storage" {
  description = "Armazenamento alocado inicial (GiB)."
  type        = number
  default     = 20
}

variable "max_allocated_storage" {
  description = "Limite de auto-scaling de armazenamento (GiB)."
  type        = number
  default     = 30
}

variable "skip_final_snapshot" {
  description = "Pular snapshot final ao destruir (apenas em ambiente de laboratorio)."
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Protecao contra delecao acidental."
  type        = bool
  default     = false
}

locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
