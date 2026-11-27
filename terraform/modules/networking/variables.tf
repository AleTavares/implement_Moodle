# Variáveis do módulo networking
# TODO: Avaliar variável para habilitar VPC Flow Logs (auditoria de tráfego)

variable "project_name" {
  description = "Prefixo dos nomes dos recursos"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
}

variable "public_subnet_cidr" {
  description = "CIDR da subnet pública"
  type        = string
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (mínimo 2, em AZs distintas)"
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_cidrs) >= 2
    error_message = "O aws_db_subnet_group exige ao menos 2 subnets privadas."
  }
}

variable "availability_zones" {
  description = "AZs, na mesma ordem das subnets privadas"
  type        = list(string)
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado no SSH da EC2"
  type        = string
}

variable "http_port" {
  description = "Porta HTTP do Moodle na EC2"
  type        = number
  default     = 80
}

variable "db_port" {
  description = "Porta do PostgreSQL"
  type        = number
  default     = 5432
}
