variable "project_name" {
  type        = string
  description = "Prefixo usado no nome dos recursos do banco de dados."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Lista de IDs das subnets privadas para o db_subnet_group (mínimo 2 AZs distintas)."
}

variable "sg_rds_id" {
  type        = string
  description = "ID do Security Group do RDS (porta 5432 restrita ao SG EC2)."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados criado no RDS."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário master do RDS PostgreSQL."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Senha master do RDS PostgreSQL. Deve ser idêntica ao SSM SecureString."
}

variable "db_instance_class" {
  type        = string
  default     = "db.t3.micro"
  description = "Classe da instância RDS."
}

variable "db_allocated_storage" {
  type        = number
  default     = 20
  description = "Armazenamento alocado em GB."
}

# TODO: Forneça db_username e db_password via terraform.tfvars — nunca commite senhas.
