# =============================================================================
# modules/networking/variables.tf — Variáveis do módulo de networking
# =============================================================================

# TODO: Considere parametrizar os CIDRs das subnets públicas e privadas para
# permitir maior flexibilidade em ambientes com múltiplas regiões ou AZs.

variable "project_name" {
  description = "Nome do projeto, usado como prefixo nas tags dos recursos."
  type        = string
}

variable "vpc_cidr" {
  description = "Bloco CIDR da VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "ssh_allowed_cidr" {
  description = "CIDR permitido para acesso SSH à instância EC2. AVISO DE SEGURANÇA: o valor padrão '0.0.0.0/0' permite acesso de qualquer IP — restrinja para o seu IP em produção."
  type        = string
  default     = "0.0.0.0/0"
}
