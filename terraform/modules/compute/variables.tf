variable "project_name" {
  description = "Prefixo dos nomes e tags."
  type        = string
}

variable "instance_type" {
  description = "Tipo da instância EC2."
  type        = string
}

variable "lab_instance_profile_name" {
  description = "Instance profile pré-existente do Learner Lab."
  type        = string
}

variable "public_subnet_id" {
  description = "Subnet pública da EC2."
  type        = string
}

variable "ec2_security_group_id" {
  description = "SG da EC2."
  type        = string
}

variable "ec2_public_key" {
  description = "Chave pública SSH."
  type        = string
  sensitive   = true
}

variable "db_host" {
  description = "Hostname do RDS."
  type        = string
}

variable "db_name" {
  description = "Nome do banco."
  type        = string
}

variable "db_username" {
  description = "Usuário do banco."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha do banco."
  type        = string
  sensitive   = true
}

variable "moodle_admin_password" {
  description = "Senha do admin do Moodle."
  type        = string
  sensitive   = true
}
