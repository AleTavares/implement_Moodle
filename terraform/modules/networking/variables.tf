# TODO: Em produção, considerar adicionar variáveis para configurar VPC Flow Logs
# e habilitar múltiplas AZs para alta disponibilidade.

variable "project_name" {
  type        = string
  description = "Prefixo utilizado na nomenclatura de todos os recursos de rede (VPC, subnets, SGs)."
}

variable "aws_region" {
  type        = string
  description = "Região AWS onde os recursos de rede serão provisionados (ex.: us-east-1)."
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR IPv4 autorizado para acesso SSH à instância EC2 (ex.: 203.0.113.10/32)."

  validation {
    condition     = can(cidrhost(var.ssh_allowed_cidr, 0))
    error_message = "ssh_allowed_cidr deve ser um CIDR IPv4 válido (ex: 203.0.113.10/32)."
  }

  # Impede abrir o SSH (porta 22) para toda a internet.
  validation {
    condition     = var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "ssh_allowed_cidr não pode ser 0.0.0.0/0: use o seu IP público com /32 (ex: 203.0.113.10/32)."
  }
}
