# Variáveis do módulo networking (design.md, seção 5.1).
# TODO: confirmar no plan/apply a oferta de t3.micro e db.t3.micro nas AZs us-east-1a e us-east-1b (L7).

variable "name_prefix" {
  description = "Prefixo usado nos nomes dos recursos."
  type        = string
  default     = "moodle-aws"
}

variable "vpc_cidr" {
  description = "CIDR da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Zonas de disponibilidade das subnets (pelo menos duas, distintas)."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]

  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "Informe pelo menos duas zonas de disponibilidade distintas."
  }
}

variable "public_subnet_cidrs" {
  description = "CIDRs das subnets públicas, na mesma ordem das zonas de disponibilidade."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas, na mesma ordem das zonas de disponibilidade."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH: o IP público do operador, em /32. Sem valor padrão."
  type        = string

  validation {
    condition     = var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "ssh_allowed_cidr não pode ser 0.0.0.0/0."
  }

  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr)) && endswith(var.ssh_allowed_cidr, "/32")
    error_message = "ssh_allowed_cidr deve ser um CIDR válido terminado em /32, por exemplo 203.0.113.10/32."
  }
}
