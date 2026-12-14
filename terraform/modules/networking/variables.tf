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

variable "vpc_cidr" {
  description = "CIDR block da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Zonas de disponibilidade (mesmo comprimento das listas de subnets)."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]

  # TODO: confirme as AZs disponíveis na conta Learn Lab antes do apply.
  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Sao necessarias pelo menos duas zonas de disponibilidade."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks das subnets públicas (uma por AZ)."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks das subnets privadas (uma por AZ)."
  type        = list(string)
  default     = ["10.0.3.0/24", "10.0.4.0/24"]
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH na porta 22. Restrinja ao seu IP em producao."
  type        = string
  default     = "0.0.0.0/0"

  # TODO: restrinja ao seu proprio IP antes do apply em producao.
  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr))
    error_message = "ssh_allowed_cidr deve ser um CIDR IPv4 valido."
  }
}

locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
