# =============================================================================
# Variáveis de Entrada para a Infraestrutura Moodle AWS
# =============================================================================

variable "aws_region" {
  description = "Região AWS para provisionamento dos recursos"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Nome do ambiente (ex: dev, staging, prod)"
  type        = string
  default     = "moodle-challenge"
}

# -----------------------------------------------------------------------------
# Credenciais para Moodle (senhas)
# As senhas devem ser configuradas via terraform.tfvars ou variáveis de ambiente
# Nunca commitar valores reais — usar *.tfvars.example como template
# -----------------------------------------------------------------------------

variable "db_password" {
  description = "Senha do banco de dados PostgreSQL"
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Senha do usuário administrador do Moodle"
  type        = string
  sensitive   = true
}

variable "public_key" {
  description = "Chave pública SSH usada no key pair da EC2"
  type        = string
}

# -----------------------------------------------------------------------------
# Configurações da instância EC2
# -----------------------------------------------------------------------------

variable "instance_type" {
  description = "Tipo da instância EC2 (t3.medium recomendado para Moodle)"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "Nome do key pair SSH para acesso à EC2"
  type        = string
  default     = "moodle_key"
}

variable "ssh_allowed_cidr" {
  description = "CIDR IPv4 permitido para SSH; use o IP público administrativo com máscara /32"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr)) && var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "Informe um CIDR IPv4 válido e restrito; 0.0.0.0/0 não é permitido para SSH."
  }
}

# -----------------------------------------------------------------------------
# Configurações do RDS
# -----------------------------------------------------------------------------

variable "db_instance_class" {
  description = "Classe da instância RDS (db.t3.micro para custo mínimo)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento RDS em GB"
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Nome do banco de dados Moodle"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário do banco de dados Moodle"
  type        = string
  default     = "moodle_admin"
}
