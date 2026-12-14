variable "aws_region" {
  description = "Região AWS onde a infraestrutura será provisionada."
  type        = string
  default     = "us-east-1"
}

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
  description = "Zonas de disponibilidade usadas pelas subnets."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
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
  description = "CIDR autorizado para acesso SSH na porta 22. Restrinja ao seu próprio IP (ex.: 203.0.113.10/32)."
  type        = string
  default     = "0.0.0.0/0"

  # TODO: em produção, restrinja ssh_allowed_cidr ao seu IP real via terraform.tfvars.
  validation {
    condition     = can(cidrnetmask(var.ssh_allowed_cidr))
    error_message = "ssh_allowed_cidr deve ser um CIDR IPv4 válido."
  }
}

variable "ec2_instance_type" {
  description = "Tipo da instância EC2 (enunciado exige t3.medium)."
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Chave pública SSH (conteúdo de ~/.ssh/id_rsa.pub). Forneça via terraform.tfvars."
  type        = string

  # TODO: forneça ec2_public_key via terraform.tfvars (não versionado).
}

variable "repository_url" {
  description = "URL do repositório Git com docker/ (Dockerfile e compose), acessível pela EC2."
  type        = string

  # TODO: aponte para o repositório remoto após o push.
}

variable "instance_profile_name" {
  description = "Nome do instance profile existente do Learn Lab (LabInstanceProfile). O papel associado é o LabRole."
  type        = string
  default     = "LabInstanceProfile"
}

variable "db_name" {
  description = "Nome do banco PostgreSQL."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do PostgreSQL."
  type        = string
  default     = "moodle_admin"
}

variable "db_password" {
  description = "Senha master do PostgreSQL (sensível, via TF_VAR_db_password)."
  type        = string
  sensitive   = true

  # TODO: forneça a senha via TF_VAR_db_password; nunca versione.
  validation {
    condition     = length(var.db_password) >= 8
    error_message = "A senha do RDS deve ter pelo menos 8 caracteres."
  }
}
