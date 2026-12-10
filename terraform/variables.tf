# =============================================================================
# variables.tf — Variáveis do root module
# =============================================================================

# TODO: Revise os valores padrão e ajuste conforme o ambiente de destino.

variable "aws_region" {
  description = "Região AWS onde os recursos serão provisionados."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nas tags dos recursos."
  type        = string
  default     = "moodle-challenge"
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "ec2_public_key" {
  description = "Chave pública SSH para o key pair da instância EC2."
  type        = string
}

variable "db_username" {
  description = "Nome de usuário do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Nome do banco de dados a ser criado no RDS."
  type        = string
  default     = "moodle"
}

variable "ssh_allowed_cidr" {
  description = "CIDR permitido para acesso SSH à instância EC2. AVISO DE SEGURANÇA: o valor padrão '0.0.0.0/0' permite acesso de qualquer IP — restrinja para o seu IP em produção."
  type        = string
  default     = "0.0.0.0/0"
}

variable "moodle_username" {
  description = "Nome do usuário administrador do Moodle."
  type        = string
}

variable "moodle_password" {
  description = "Senha do usuário administrador do Moodle."
  type        = string
  sensitive   = true
}

variable "moodle_site_name" {
  description = "Nome do site Moodle exibido na interface."
  type        = string
  default     = "Moodle Challenge"
}

variable "repository_url" {
  description = "URL do repositório Git contendo o projeto Moodle Docker."
  type        = string
}

variable "repository_ref" {
  description = "Branch ou tag do repositório Git a ser clonado."
  type        = string
  default     = "main"
}
