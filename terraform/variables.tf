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
}
