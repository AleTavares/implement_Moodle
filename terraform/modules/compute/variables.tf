# Interface do módulo compute
# TODO: Parametrizar o tamanho do disco raiz caso o moodledata cresça

variable "project_name" {
  description = "Prefixo dos nomes dos recursos"
  type        = string
}

variable "public_subnet_id" {
  description = "Subnet pública vinda do módulo networking"
  type        = string
}

variable "ec2_security_group" {
  description = "ID do SG da EC2 vindo do módulo networking"
  type        = string
}

variable "rds_endpoint" {
  description = "Endpoint (hostname) do RDS vindo do módulo database"
  type        = string
}

variable "rds_port" {
  description = "Porta do RDS"
  type        = number
  default     = 5432
}

variable "instance_type" {
  description = "Tipo da instância (Moodle precisa de ~4 GB de RAM)"
  type        = string
  default     = "t3.medium"
}

variable "instance_profile_name" {
  description = "Instance profile pré-existente do Learn Lab"
  type        = string
  default     = "LabInstanceProfile"
}

variable "ec2_public_key" {
  description = "Chave pública SSH para o aws_key_pair (vazio = sem key pair)"
  type        = string
  default     = ""
}

variable "repo_url" {
  description = "Repositório clonado pela EC2 para obter docker/"
  type        = string
}

variable "db_name" {
  description = "Nome do banco do Moodle"
  type        = string
}

variable "db_username" {
  description = "Usuário do banco"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha do banco"
  type        = string
  sensitive   = true
}

variable "moodle_admin_password" {
  description = "Senha do admin do Moodle"
  type        = string
  sensitive   = true
}
