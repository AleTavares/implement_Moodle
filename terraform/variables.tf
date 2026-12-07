# Variáveis do módulo raiz (design.md, seção 5.4). Valores sensíveis entram por TF_VAR_*, nunca em arquivo.
# TODO: avaliar um gerenciador de segredos para db_password e moodle_admin_password; no Lab entram por TF_VAR_* e ficam no tfstate local (R15).

variable "name_prefix" {
  description = "Prefixo usado nos nomes dos recursos."
  type        = string
  default     = "moodle-aws"
}

variable "ssh_allowed_cidr" {
  description = "CIDR autorizado para SSH: o IP público do operador, em /32. Sem valor padrão; entra por TF_VAR_ssh_allowed_cidr."
  type        = string
}

variable "key_name" {
  description = "Nome do key pair do Learner Lab."
  type        = string
  default     = "vockey"
}

variable "root_volume_size" {
  description = "Tamanho do volume raiz gp3 da EC2, em GB."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Nome do banco de dados criado no RDS."
  type        = string
  default     = "moodle"
}

variable "db_username" {
  description = "Usuário administrador do banco."
  type        = string
  default     = "moodle"
}

variable "db_password" {
  description = "Senha do banco. Sem valor padrão; entra por TF_VAR_db_password."
  type        = string
  sensitive   = true
}

variable "moodle_admin_user" {
  description = "Usuário administrador do Moodle."
  type        = string
  default     = "admin"
}

variable "moodle_admin_email" {
  description = "E-mail do administrador do Moodle."
  type        = string
  default     = "admin@example.com"
}

variable "moodle_admin_password" {
  description = "Senha do administrador do Moodle. Sem valor padrão; entra por TF_VAR_moodle_admin_password."
  type        = string
  sensitive   = true
}

variable "repo_url" {
  description = "URL do repositório público clonado pela EC2."
  type        = string
  default     = "https://github.com/fehhnovais/implement_Moodle.git"
}

variable "repo_ref" {
  description = "Referência (branch ou tag) do repositório clonada pela EC2."
  type        = string
  default     = "main"
}
