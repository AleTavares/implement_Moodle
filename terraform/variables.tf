# =============================================================================
# Variáveis raiz — Moodle Docker AWS Challenge
# Valores reais ficam em terraform.tfvars (ignorado pelo Git).
# TODO: Preencha terraform.tfvars a partir de terraform.tfvars.example.
# =============================================================================

variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "Região AWS onde os recursos serão provisionados."
}

variable "project_name" {
  type        = string
  default     = "moodle-challenge"
  description = "Prefixo usado no nome dos recursos AWS."
}

# -----------------------------------------------------------------------------
# Rede
# -----------------------------------------------------------------------------

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block da VPC principal."
}

variable "public_subnet_cidr" {
  type        = string
  default     = "10.0.1.0/24"
  description = "CIDR da subnet pública (EC2)."
}

variable "private_subnet_cidr_a" {
  type        = string
  default     = "10.0.2.0/24"
  description = "CIDR da subnet privada AZ-A (RDS instância ativa)."
}

variable "private_subnet_cidr_b" {
  type        = string
  default     = "10.0.3.0/24"
  description = "CIDR da subnet privada AZ-B (obrigatória para db_subnet_group)."
}

variable "availability_zone_a" {
  type        = string
  default     = "us-east-1a"
  description = "AZ principal para subnet pública e subnet privada A."
}

variable "availability_zone_b" {
  type        = string
  default     = "us-east-1b"
  description = "AZ secundária para subnet privada B (obrigatória pelo db_subnet_group)."
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado para SSH na EC2. AVISO: restrinja ao seu IP /32 em vez de 0.0.0.0/0."
}

# -----------------------------------------------------------------------------
# Compute
# -----------------------------------------------------------------------------

variable "ec2_instance_type" {
  type        = string
  default     = "t3.medium"
  description = "Tipo da instância EC2 (rubrica exige t3.medium)."
}

variable "ec2_public_key" {
  type        = string
  sensitive   = true
  description = "Conteúdo da chave pública SSH (formato OpenSSH). Gerada com: ssh-keygen -t ed25519 -f ~/.ssh/moodle_key"
}

variable "ec2_root_volume_size" {
  type        = number
  default     = 20
  description = "Tamanho em GB do volume raiz gp3 da EC2."
}

# -----------------------------------------------------------------------------
# Banco de dados
# -----------------------------------------------------------------------------

variable "db_name" {
  type        = string
  default     = "moodle"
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
  description = "Senha master do RDS PostgreSQL. Deve ser idêntica ao valor no SSM SecureString."
}

variable "db_instance_class" {
  type        = string
  default     = "db.t3.micro"
  description = "Classe da instância RDS (rubrica exige db.t3.micro)."
}

variable "db_allocated_storage" {
  type        = number
  default     = 20
  description = "Armazenamento alocado em GB para o RDS (rubrica exige 20 GB)."
}

# -----------------------------------------------------------------------------
# SSM — nomes dos parâmetros (sem valores — valores configurados manualmente)
# -----------------------------------------------------------------------------

variable "ssm_db_password_name" {
  type        = string
  default     = "/moodle-challenge/db_password"
  description = "Nome do parâmetro SSM SecureString com a senha do RDS. Configure antes do apply: aws ssm put-parameter --name <nome> --value <senha> --type SecureString --overwrite"
}

variable "ssm_moodle_admin_password_name" {
  type        = string
  default     = "/moodle-challenge/moodle_admin_password"
  description = "Nome do parâmetro SSM SecureString com a senha do admin Moodle. Configure antes do apply."
}

variable "moodle_admin_user" {
  type        = string
  default     = "admin"
  description = "Nome do usuário administrador do Moodle."
}

variable "moodle_site_name" {
  type        = string
  default     = "Moodle Challenge"
  description = "Nome exibido no site Moodle."
}
