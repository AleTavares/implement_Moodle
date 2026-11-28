variable "project_name" {
  type        = string
  description = "Prefixo usado no nome dos recursos de compute."
}

variable "public_subnet_id" {
  type        = string
  description = "ID da subnet pública onde a EC2 será provisionada."
}

variable "sg_ec2_id" {
  type        = string
  description = "ID do Security Group da EC2."
}

variable "ec2_instance_type" {
  type        = string
  default     = "t3.medium"
  description = "Tipo da instância EC2."
}

variable "ec2_public_key" {
  type        = string
  sensitive   = true
  description = "Conteúdo da chave pública SSH (formato OpenSSH)."
}

variable "ec2_root_volume_size" {
  type        = number
  default     = 20
  description = "Tamanho em GB do volume raiz gp3 da EC2."
}

variable "rds_host" {
  type        = string
  description = "Hostname do RDS (sem porta) para o Moodle conectar."
}

variable "rds_port" {
  type        = number
  default     = 5432
  description = "Porta do RDS PostgreSQL."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados no RDS."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Usuário do banco de dados no RDS."
}

variable "ssm_db_password_name" {
  type        = string
  description = "Nome do parâmetro SSM SecureString com a senha do RDS."
}

variable "ssm_moodle_admin_password_name" {
  type        = string
  description = "Nome do parâmetro SSM SecureString com a senha do admin Moodle."
}

variable "moodle_admin_user" {
  type        = string
  default     = "admin"
  description = "Usuário administrador do Moodle."
}

variable "moodle_site_name" {
  type        = string
  default     = "Moodle Challenge"
  description = "Nome do site Moodle."
}

# TODO: Forneça ec2_public_key via terraform.tfvars — nunca commite a chave privada.
