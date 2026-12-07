# TODO: Implementação completa das variáveis deste módulo (EC2, key pair, user_data, LabRole)
# será realizada na spec terraform-compute.

variable "project_name" {
  type        = string
  description = "Prefixo utilizado na nomenclatura dos recursos do módulo compute."
}

variable "aws_region" {
  type        = string
  description = "Região AWS onde os recursos de compute serão provisionados."
}
