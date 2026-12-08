# TODO: em produção, considerar armazenar db_username e db_password no AWS Secrets Manager
# e recuperá-los via data source, eliminando a passagem de credenciais como variáveis Terraform.

variable "project_name" {
  type        = string
  description = "Prefixo utilizado na nomenclatura dos recursos do banco de dados."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "Lista de IDs das subnets privadas que compõem o subnet group do RDS (mínimo duas AZs)."
}

variable "rds_security_group_id" {
  type        = string
  description = "ID do Security Group do RDS; permite tráfego exclusivamente a partir do SG da EC2 na porta 5432."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário master do RDS PostgreSQL."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Senha master do RDS PostgreSQL."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados inicial criado na instância RDS."
}
