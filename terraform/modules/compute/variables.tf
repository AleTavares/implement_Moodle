# TODO: Ajuste o default de instance_type para t3.large se a carga aumentar

variable "subnet_id" {
  type        = string
  description = "ID da subnet publica onde a EC2 sera criada"
}

variable "security_group_id" {
  type        = string
  description = "ID do Security Group da EC2"
}

variable "public_key_material" {
  type        = string
  description = "Conteudo da chave publica SSH"
}

variable "db_host" {
  type        = string
  description = "Hostname do RDS (output do modulo database)"
}

variable "db_port" {
  type        = string
  description = "Porta do PostgreSQL"
  default     = "5432"
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados Moodle"
}

variable "db_user" {
  type        = string
  description = "Usuario do banco de dados"
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do banco de dados"
  sensitive   = true
}

variable "instance_type" {
  type        = string
  description = "Tipo da instancia EC2"
  default     = "t3.medium"
}

variable "moodle_admin_password" {
  type        = string
  description = "Senha do administrador do Moodle. Informe via TF_VAR_moodle_admin_password ou terraform.tfvars."
  sensitive   = true
}
