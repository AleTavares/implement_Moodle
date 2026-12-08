# TODO: Adicionar validação do tipo de instância EC2 permitido (ex.: lista de tipos válidos
# para o AWS Learn Lab) a fim de evitar erros de provisionamento em produção.

# -----------------------------------------------------------------------------
# Variáveis gerais
# -----------------------------------------------------------------------------

variable "aws_region" {
  type        = string
  description = "Região AWS onde os recursos serão provisionados."
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Prefixo utilizado na nomenclatura de todos os recursos AWS do projeto."
}

variable "ec2_instance_type" {
  type        = string
  description = "Tipo da instância EC2 que executará o Moodle (ex.: t3.medium)."
  default     = "t3.medium"
}

# -----------------------------------------------------------------------------
# Variáveis de rede
# -----------------------------------------------------------------------------

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR IPv4 autorizado para acesso SSH à instância EC2 (ex.: 203.0.113.10/32)."
}

# -----------------------------------------------------------------------------
# Variáveis do banco de dados
# -----------------------------------------------------------------------------

variable "db_name" {
  type        = string
  description = "Nome do banco de dados inicial criado na instância RDS PostgreSQL."
}

variable "db_username" {
  type        = string
  description = "Usuário master da instância RDS PostgreSQL."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do usuário master da instância RDS PostgreSQL."
  sensitive   = true

  # Regras da AWS para senha do RDS (8–41, sem / @ " e espaço) + sem ' (quebraria o .env na EC2)
  validation {
    condition     = length(var.db_password) >= 8 && length(var.db_password) <= 41 && !can(regex("[/@\"' ]", var.db_password))
    error_message = "db_password deve ter de 8 a 41 caracteres e não pode conter /, @, \", ' nem espaço."
  }
}

# -----------------------------------------------------------------------------
# Variáveis de acesso e segredos da aplicação
# -----------------------------------------------------------------------------

variable "ec2_public_key" {
  type        = string
  description = "Chave pública no formato OpenSSH a ser instalada na instância EC2 para acesso SSH."
  sensitive   = true
}

variable "moodle_admin_password" {
  type        = string
  description = "Senha do usuário administrador criado durante a instalação automática do Moodle."
  sensitive   = true

  # Política padrão de senha do Moodle; sem ' (quebraria o .env na EC2)
  validation {
    condition = (
      length(var.moodle_admin_password) >= 8 &&
      can(regex("[A-Z]", var.moodle_admin_password)) &&
      can(regex("[a-z]", var.moodle_admin_password)) &&
      can(regex("[0-9]", var.moodle_admin_password)) &&
      can(regex("[^A-Za-z0-9]", var.moodle_admin_password)) &&
      !can(regex("'", var.moodle_admin_password))
    )
    error_message = "moodle_admin_password precisa de 8+ caracteres, com maiúscula, minúscula, número e símbolo, e não pode conter '."
  }
}
