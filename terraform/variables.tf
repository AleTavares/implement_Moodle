# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.
variable "aws_region" {
  description = "RegiÃ£o AWS"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nome do projeto"
  type        = string
  default     = "moodle-challenge"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "ec2_instance_type" {
  description = "Tipo da instÃ¢ncia EC2"
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Chave pÃºblica SSH"
  type        = string
  sensitive   = true
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH"
  type        = string
}

variable "db_name" {
  description = "Nome do banco Moodle"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "UsuÃ¡rio do RDS"
  type        = string
  default     = "moodleadmin"
}

variable "db_password" {
  description = "Senha do RDS"
  type        = string
  sensitive   = true
}

variable "moodle_admin_password" {
  description = "Senha do administrador Moodle"
  type        = string
  sensitive   = true
}

variable "github_repo_url" {
  description = "URL pÃºblica do repositÃ³rio do projeto"
  type        = string
  default     = "https://github.com/Pablao02/implement_Moodle.git"
}

