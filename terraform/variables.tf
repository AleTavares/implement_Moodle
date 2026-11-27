# Variáveis raiz do projeto Moodle na AWS (Learn Lab)
# TODO: Migrar as senhas para o AWS Secrets Manager quando sair do Learn Lab

variable "aws_region" {
  description = "Região AWS (o Learn Lab só permite us-east-1)"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo usado nos nomes e tags dos recursos"
  type        = string
  default     = "moodle-challenge"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR da subnet pública (EC2)"
  type        = string
  default     = "10.0.1.0/24"
}

variable "private_subnet_cidrs" {
  description = "CIDRs das subnets privadas (RDS) — uma por AZ"
  type        = list(string)
  default     = ["10.0.2.0/24", "10.0.3.0/24"]
}

variable "availability_zones" {
  description = "AZs usadas: a primeira recebe a subnet pública; o RDS exige 2 AZs"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado no SSH da EC2 (use o seu IP/32, nunca 0.0.0.0/0)"
  type        = string

  validation {
    condition     = can(cidrhost(var.ssh_allowed_cidr, 0)) && var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "Informe um CIDR válido e restrito (ex.: 203.0.113.10/32), não 0.0.0.0/0."
  }
}

variable "instance_type" {
  description = "Tipo da EC2 do Moodle"
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Chave pública SSH (opcional; vazio = sem key pair)"
  type        = string
  default     = ""
}

variable "repo_url" {
  description = "Fork clonado pela EC2 no boot (precisa ser público)"
  type        = string
  default     = "https://github.com/MarcosSantt/implement_Moodle.git"
}

variable "db_name" {
  description = "Nome do banco do Moodle no RDS"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS"
  type        = string
  default     = "moodleadmin"
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do RDS (definir no terraform.tfvars)"
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.db_password) >= 8
    error_message = "A senha do RDS precisa ter ao menos 8 caracteres."
  }
}

variable "moodle_admin_password" {
  description = "Senha do usuário admin do Moodle"
  type        = string
  sensitive   = true
}
