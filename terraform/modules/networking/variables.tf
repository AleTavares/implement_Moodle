# =============================================================================
# Módulo Networking — Variáveis de Entrada
# =============================================================================

variable "environment" {
  description = "Nome do ambiente (ex: dev, staging, prod)"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_cidr" {
  description = "CIDR da subnet pública (para EC2)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_cidr_az1" {
  description = "CIDR da subnet privada AZ-A (para RDS)"
  type        = string
  default     = "10.0.2.0/24"
}

variable "private_cidr_az2" {
  description = "CIDR da subnet privada AZ-B (para RDS)"
  type        = string
  default     = "10.0.3.0/24"
}

variable "availability_zone" {
  description = "Zona de disponibilidade principal (AZ-A)"
  type        = string
  default     = "us-east-1a"
}

variable "availability_zone_2" {
  description = "Segunda zona de disponibilidade para o subnet group do RDS"
  type        = string
}

variable "ssh_cidr" {
  description = "CIDR permitido para acesso SSH (não 0.0.0.0/0 em produção)"
  type        = string
  default     = "0.0.0.0/0"
}
