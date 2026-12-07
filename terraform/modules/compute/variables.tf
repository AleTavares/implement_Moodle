# Variáveis do módulo compute (design.md, seção 5.3).
# TODO: confirmar no plan/apply a aceitação do volume gp3 de 20 GB criptografado e ajustar root_volume_size se preciso (L2).

variable "name_prefix" {
  description = "Prefixo usado nos nomes dos recursos."
  type        = string
  default     = "moodle-aws"
}

variable "subnet_id" {
  description = "ID da subnet pública onde a EC2 é criada."
  type        = string
}

variable "security_group_id" {
  description = "ID do Security Group da EC2 (sg-app)."
  type        = string
}

variable "key_name" {
  description = "Nome do key pair do Learner Lab."
  type        = string
  default     = "vockey"
}

variable "instance_type" {
  description = "Tipo da instância EC2."
  type        = string
  default     = "t3.micro"
}

variable "instance_profile_name" {
  description = "Instance profile existente no Learner Lab (obtido por data source, sem criar IAM)."
  type        = string
  default     = "LabInstanceProfile"
}

variable "root_volume_size" {
  description = "Tamanho do volume raiz gp3 em GB."
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 16
    error_message = "O volume raiz deve ter no mínimo 16 GB."
  }
}

variable "db_host" {
  description = "Host (DNS) do RDS."
  type        = string
}

variable "db_port" {
  description = "Porta do RDS."
  type        = number
}

variable "db_name" {
  description = "Nome do banco de dados."
  type        = string
}

variable "db_username" {
  description = "Usuário do banco de dados."
  type        = string
}

variable "db_password" {
  description = "Senha do banco. Sem valor padrão."
  type        = string
  sensitive   = true
}

variable "moodle_admin_user" {
  description = "Usuário administrador do Moodle."
  type        = string
  default     = "admin"

  validation {
    condition     = can(regex("^[a-z0-9._-]+$", var.moodle_admin_user))
    error_message = "O usuário administrador deve ter apenas minúsculas, números, ponto, hífen ou sublinhado."
  }
}

variable "moodle_admin_email" {
  description = "E-mail do administrador do Moodle."
  type        = string
  default     = "admin@example.com"

  validation {
    condition     = can(regex("^[^\\s'\"@]+@[^\\s'\"@]+$", var.moodle_admin_email))
    error_message = "Informe um e-mail sem espaços nem aspas."
  }
}

variable "compose_version" {
  description = "Versão fixa do Docker Compose v2 instalado como plugin (tarefa 10)."
  type        = string
  default     = "v5.7.2"

  validation {
    condition     = can(regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$", var.compose_version))
    error_message = "A versão do Compose deve ter o formato vX.Y.Z, por exemplo v5.7.2."
  }
}

variable "moodle_admin_password" {
  description = "Senha do administrador do Moodle. Sem valor padrão; entra por TF_VAR_moodle_admin_password."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.moodle_admin_password) >= 8
    error_message = "A senha do administrador do Moodle deve ter no mínimo 8 caracteres."
  }

  validation {
    condition = (
      can(regex("[A-Z]", var.moodle_admin_password)) &&
      can(regex("[a-z]", var.moodle_admin_password)) &&
      can(regex("[0-9]", var.moodle_admin_password)) &&
      can(regex("[^A-Za-z0-9]", var.moodle_admin_password))
    )
    error_message = "A senha do administrador do Moodle deve ter maiúscula, minúscula, número e caractere especial."
  }
}

variable "repo_url" {
  description = "URL do repositório público clonado pela EC2."
  type        = string
  default     = "https://github.com/fehhnovais/implement_Moodle.git"

  validation {
    condition     = can(regex("^https://[^\\s'\"]+$", var.repo_url))
    error_message = "A URL do repositório deve começar com https:// e não ter espaços nem aspas."
  }
}

variable "repo_ref" {
  description = "Referência (branch ou tag) do repositório clonada pela EC2."
  type        = string
  default     = "main"

  validation {
    condition     = can(regex("^[A-Za-z0-9._/-]+$", var.repo_ref))
    error_message = "A referência deve ter apenas letras, números, ponto, barra, hífen ou sublinhado."
  }
}
