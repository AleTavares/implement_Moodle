variable "aws_region" {
  description = "Região AWS (o Learner Lab usa us-east-1)."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefixo usado nos nomes e tags dos recursos."
  type        = string
  default     = "moodle-challenge"
}

variable "ec2_instance_type" {
  description = "Tipo da instância EC2 que roda o Moodle."
  type        = string
  default     = "t3.micro"
}

variable "lab_instance_profile_name" {
  description = "Instance profile pré-existente do Learner Lab (contém a role LabRole)."
  type        = string
  default     = "LabInstanceProfile"
}

variable "ssh_allowed_cidr" {
  description = "CIDR liberado para SSH (porta 22): o seu IP público /32 (curl -s https://checkip.amazonaws.com)."
  type        = string

  validation {
    condition     = can(cidrhost(var.ssh_allowed_cidr, 0)) && var.ssh_allowed_cidr != "0.0.0.0/0"
    error_message = "Informe um CIDR válido restrito ao seu IP (ex.: 203.0.113.10/32); 0.0.0.0/0 não é permitido."
  }
}

variable "ec2_public_key" {
  description = "Chave pública SSH (conteúdo do arquivo .pub) para o key pair da EC2."
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "Nome do banco PostgreSQL do Moodle."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do RDS (>= 8 caracteres, sem / @ \" ' ou espaço)."
  type        = string
  sensitive   = true
}

variable "moodle_admin_password" {
  description = "Senha do usuário admin do Moodle (>= 8 caracteres com maiúscula, minúscula, dígito e símbolo, sem ')."
  type        = string
  sensitive   = true
}
