# =============================================================================
# Módulo compute — variáveis de entrada
# =============================================================================

variable "project_name" {
  type        = string
  description = "Prefixo aplicado ao nome dos recursos de compute."
}

variable "public_subnet_id" {
  type        = string
  description = "ID da subnet pública onde a instância EC2 será provisionada."
}

variable "ec2_security_group_id" {
  type        = string
  description = "ID do Security Group da EC2 (portas 80 e 22)."
}

# TODO: Ajuste o tipo de instância se necessário; t3.medium é o mínimo recomendado para Moodle 4.x.
variable "ec2_instance_type" {
  type        = string
  description = "Tipo da instância EC2."
  default     = "t3.medium"
}

variable "public_key" {
  type        = string
  description = "Conteúdo da chave pública SSH para o aws_key_pair (saída de: cat ~/.ssh/id_rsa.pub)."
}

variable "lab_instance_profile" {
  type        = string
  description = "Nome do IAM Instance Profile pré-existente no AWS Learner Lab."
  default     = "LabInstanceProfile"
}

variable "db_host" {
  type        = string
  description = "Endpoint do RDS PostgreSQL (endereço sem porta)."
}

variable "db_port" {
  type        = number
  description = "Porta do RDS PostgreSQL."
  default     = 5432
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados PostgreSQL."
}

variable "db_user" {
  type        = string
  description = "Usuário do banco de dados PostgreSQL."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do banco de dados PostgreSQL."
  sensitive   = true
}

variable "moodle_admin_pass" {
  type        = string
  description = "Senha do administrador do Moodle. Nunca use valor padrão em produção."
  sensitive   = true
}
