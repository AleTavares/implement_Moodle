# =============================================================================
# modules/compute/variables.tf — Variáveis do módulo de compute
# =============================================================================

# TODO: Considere parametrizar o instance_type para permitir ajuste de tamanho
# sem alterar o código do módulo (ex.: t3.medium para dev, m5.large para prod).

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nas tags dos recursos."
  type        = string
}

variable "public_subnet_id" {
  description = "ID da subnet pública onde a instância EC2 será criada."
  type        = string
}

variable "sg_ec2_id" {
  description = "ID do Security Group a ser associado à instância EC2."
  type        = string
}

variable "ec2_public_key" {
  description = "Chave pública SSH para o key pair da instância EC2."
  type        = string
}

variable "db_host" {
  description = "Endereço (hostname) do endpoint da instância RDS."
  type        = string
}

variable "db_port" {
  description = "Porta de conexão da instância RDS."
  type        = number
}

variable "db_name" {
  description = "Nome do banco de dados no RDS."
  type        = string
}

variable "db_username" {
  description = "Nome de usuário do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Senha do banco de dados RDS."
  type        = string
  sensitive   = true
}

variable "moodle_username" {
  description = "Nome do usuário administrador do Moodle."
  type        = string
}

variable "moodle_password" {
  description = "Senha do usuário administrador do Moodle."
  type        = string
  sensitive   = true
}

variable "moodle_site_name" {
  description = "Nome do site Moodle exibido na interface."
  type        = string
}

variable "repository_url" {
  description = "URL do repositório Git contendo o projeto Moodle Docker."
  type        = string
}

variable "repository_ref" {
  description = "Branch ou tag do repositório Git a ser clonado."
  type        = string
}
