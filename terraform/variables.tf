# =============================================================================
# Variáveis raiz — Moodle Docker AWS Challenge
# Copie terraform.tfvars.example para terraform.tfvars e preencha os valores.
# NUNCA commite terraform.tfvars com senhas reais (já coberto pelo .gitignore).
# =============================================================================

# TODO: Ajuste aws_region caso o professor indique outra região.
variable "aws_region" {
  type        = string
  description = "Região AWS onde todos os recursos serão provisionados."
  default     = "us-east-1"
}

variable "project_name" {
  type        = string
  description = "Prefixo aplicado ao nome de todos os recursos AWS criados."
  default     = "moodle-challenge"
}

# TODO: Ajuste o tipo de instância se necessário; t3.medium é o mínimo recomendado para Moodle.
variable "ec2_instance_type" {
  type        = string
  description = "Tipo da instância EC2 que executará o Moodle."
  default     = "t3.medium"
}

variable "ec2_public_key" {
  type        = string
  description = "Conteúdo da chave pública SSH para o aws_key_pair da EC2 (saída de: cat ~/.ssh/id_rsa.pub)."
}

# TODO: Restrinja ao seu IP real em produção; 0.0.0.0/0 deixa SSH aberto para a internet.
variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado a conectar via SSH na porta 22 da EC2. Use seu IP: ex. 203.0.113.10/32."
}

variable "db_name" {
  type        = string
  description = "Nome do banco de dados PostgreSQL criado no RDS."
  default     = "moodle"
}

variable "db_username" {
  type        = string
  description = "Usuário administrador do banco de dados RDS."
  sensitive   = true
}

variable "db_password" {
  type        = string
  description = "Senha do usuário administrador do banco de dados RDS."
  sensitive   = true
}

variable "moodle_admin_pass" {
  type        = string
  description = "Senha do administrador do Moodle (admin/cli/install.php --adminpass)."
  sensitive   = true
}
