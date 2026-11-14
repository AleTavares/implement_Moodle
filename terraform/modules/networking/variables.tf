# =============================================================================
# Módulo networking — variáveis de entrada
# =============================================================================

variable "project_name" {
  type        = string
  description = "Prefixo aplicado ao nome de todos os recursos de rede."
}

# TODO: Ajuste o CIDR da VPC se houver conflito com outras VPCs na conta.
variable "vpc_cidr" {
  type        = string
  description = "Bloco CIDR da VPC principal."
  default     = "10.0.0.0/16"
}

# TODO: Restrinja ao seu IP real: ex. "203.0.113.10/32". "0.0.0.0/0" expõe SSH à internet.
variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado a conectar via SSH (porta 22) na EC2. Restrinja ao seu IP em produção."
}
