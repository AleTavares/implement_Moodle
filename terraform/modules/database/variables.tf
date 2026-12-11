# Interface do módulo database (já definida para encaixar com o networking)
# TODO: Ajustar instance_class/allocated_storage se o Moodle crescer além do Lab

variable "project_name" {
  description = "Prefixo dos nomes dos recursos"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas (2 AZs) vindas do módulo networking"
  type        = list(string)
}

variable "rds_security_group" {
  description = "ID do SG do RDS vindo do módulo networking"
  type        = string
}

variable "db_name" {
  description = "Nome do banco do Moodle"
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário master do RDS"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha master do RDS (vem do terraform.tfvars, nunca do código)"
  type        = string
  sensitive   = true
}

variable "engine_version" {
  description = "Versão major do PostgreSQL"
  type        = string
  default     = "15"
}

variable "instance_class" {
  description = "Classe da instância RDS (Learn Lab: db.t3.micro)"
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento em GB"
  type        = number
  default     = 20
}
