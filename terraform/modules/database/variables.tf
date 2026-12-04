# Variáveis do módulo database (design.md, seção 5.2).
# TODO: confirmar no plan/apply a aceitação de PostgreSQL 15.19, db.t3.micro e gp3 criptografado pelo Lab (L6).

variable "name_prefix" {
  description = "Prefixo usado nos nomes dos recursos."
  type        = string
  default     = "moodle-aws"
}

variable "private_subnet_ids" {
  description = "IDs das subnets privadas do DB Subnet Group (pelo menos duas, em AZs distintas)."
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "O DB Subnet Group exige pelo menos duas subnets privadas."
  }
}

variable "rds_security_group_id" {
  description = "ID do Security Group do RDS (sg-db)."
  type        = string
}

variable "db_name" {
  description = "Nome do banco de dados criado no RDS."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário administrador do banco."
  type        = string
  default     = "moodle"
}

variable "db_password" {
  description = "Senha do banco. Sem valor padrão; entra por TF_VAR_db_password."
  type        = string
  sensitive   = true
}

variable "engine_version" {
  description = "Versão do PostgreSQL pretendida (revisável conforme a disponibilidade)."
  type        = string
  default     = "15.19"
}

variable "instance_class" {
  description = "Classe da instância RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Armazenamento gp3 em GB (mínimo 20)."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20
    error_message = "O armazenamento gp3 do RDS exige no mínimo 20 GB."
  }
}
