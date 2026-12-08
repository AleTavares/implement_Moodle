# TODO: em produção, receber o ARN de um segredo (Secrets Manager) em vez das
# senhas em texto, para que elas não passem pelo user_data.

# -----------------------------------------------------------------------------
# Instância
# -----------------------------------------------------------------------------

variable "project_name" {
  type        = string
  description = "Prefixo utilizado na nomenclatura dos recursos do módulo compute."
}

variable "ec2_instance_type" {
  type        = string
  description = "Tipo da instância EC2 que executa o Moodle (ex.: t3.medium)."
}

variable "ec2_public_key" {
  type        = string
  description = "Chave pública no formato OpenSSH registrada no aws_key_pair para acesso SSH."
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Rede (vindas do módulo networking)
# -----------------------------------------------------------------------------

variable "public_subnet_id" {
  type        = string
  description = "ID da subnet pública onde a EC2 é criada."
}

variable "ec2_security_group_id" {
  type        = string
  description = "ID do Security Group da EC2 (HTTP 80 público, SSH 22 restrito)."
}

# -----------------------------------------------------------------------------
# Banco de dados (vindas do módulo database e da raiz)
# -----------------------------------------------------------------------------

variable "db_host" {
  type        = string
  description = "Hostname do RDS PostgreSQL, sem porta (aws_db_instance.address)."
}

variable "db_port" {
  type        = number
  description = "Porta do RDS PostgreSQL."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados do Moodle no RDS."
}

variable "db_username" {
  type        = string
  description = "Usuário master do RDS, usado pelo Moodle."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do usuário master do RDS, usada pelo Moodle."
  sensitive   = true
}

# -----------------------------------------------------------------------------
# Moodle
# -----------------------------------------------------------------------------

variable "moodle_admin_password" {
  type        = string
  description = "Senha do usuário admin criado pela instalação automática do Moodle."
  sensitive   = true
}
