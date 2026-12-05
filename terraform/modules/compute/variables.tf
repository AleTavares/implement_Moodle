# =============================================================================
# Módulo Compute — Variáveis de Entrada
# =============================================================================

variable "environment" {
  description = "Nome do ambiente"
  type        = string
}

variable "instance_type" {
  description = "Tipo da instância EC2 (t3.medium recomendado para Moodle)"
  type        = string
  default     = "t3.medium"
}

variable "key_name" {
  description = "Nome do key pair SSH"
  type        = string
  default     = "moodle_key"
}

variable "public_key" {
  description = "Chave pública SSH para o key pair da EC2"
  type        = string
}

variable "subnet_id" {
  description = "ID da subnet pública para a EC2"
  type        = string
}

variable "vpc_security_group_id" {
  description = "ID do security group da EC2"
  type        = string
}

variable "db_security_group_id" {
  description = "ID do security group do RDS (para referência)"
  type        = string
}

variable "region" {
  description = "Região AWS"
  type        = string
}

variable "db_endpoint" {
  description = "Endpoint do RDS PostgreSQL"
  type        = string
}

variable "db_name" {
  description = "Nome do banco Moodle no RDS"
  type        = string
}

variable "db_username" {
  description = "Usuário do banco Moodle no RDS"
  type        = string
}

variable "db_password" {
  description = "Senha do banco de dados RDS"
  type        = string
  sensitive   = true
}

variable "admin_password" {
  description = "Senha do administrador do Moodle"
  type        = string
  sensitive   = true
}
