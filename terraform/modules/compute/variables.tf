variable "project_name" {
  description = "Nome do projeto usado como prefixo nos recursos."
  type        = string
  default     = "moodle"
}

variable "environment" {
  description = "Ambiente de implantação (ex.: dev, prod)."
  type        = string
  default     = "dev"
}

variable "public_subnet_id" {
  description = "ID da subnet publica (modulo networking)."
  type        = string
}

variable "ec2_security_group_id" {
  description = "ID do security group da EC2 (modulo networking)."
  type        = string
}

variable "ec2_instance_type" {
  description = "Tipo da instancia EC2. O enunciado exige t3.medium."
  type        = string
  default     = "t3.medium"

  # TODO: nao alterar para tipos fora dos permitidos no Learn Lab.
  validation {
    condition     = var.ec2_instance_type == "t3.medium"
    error_message = "O enunciado exige instance_type = t3.medium."
  }
}

variable "ec2_public_key" {
  description = "Chave publica SSH (conteudo de ~/.ssh/id_rsa.pub). Forneca via tfvars."
  type        = string

  # TODO: forneca ec2_public_key via terraform.tfvars (nao versionado).
}

variable "instance_profile_name" {
  description = "Nome do instance profile existente do Learn Lab (LabInstanceProfile). O papel associado e o LabRole."
  type        = string
  default     = "LabInstanceProfile"
}

variable "repository_url" {
  description = "URL do repositorio com os arquivos Docker (docker-compose.yml, Dockerfile)."
  type        = string

  # TODO: aponte para o repositorio Git acessivel pela EC2.
}

variable "root_volume_size" {
  description = "Tamanho do volume EBS raiz (GiB)."
  type        = number
  default     = 30
}

variable "db_host" {
  description = "Endereco do RDS (modulo database)."
  type        = string
}

variable "db_port" {
  description = "Porta do RDS."
  type        = number
  default     = 5432
}

variable "db_name" {
  description = "Nome do banco PostgreSQL."
  type        = string
}

variable "db_user" {
  description = "Usuario do banco PostgreSQL."
  type        = string
}

variable "db_password" {
  description = "Senha do banco PostgreSQL (sensivel, sem valor fixo)."
  type        = string
  sensitive   = true

  # TODO: forneça via TF_VAR_db_password; nunca versione.
}

locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}
