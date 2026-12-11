variable "project_name" {
  description = "Prefixo dos nomes e tags."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "AVISO DE SEGURANÇA: CIDR liberado para SSH; restrinja ao seu IP /32."
  type        = string
}
