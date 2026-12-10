variable "project_name" {
  type        = string
  description = "Prefixo usado no nome dos recursos de rede."
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block da VPC."
}

variable "public_subnet_cidr" {
  type        = string
  description = "CIDR da subnet pública (EC2)."
}

variable "private_subnet_cidr_a" {
  type        = string
  description = "CIDR da subnet privada AZ-A."
}

variable "private_subnet_cidr_b" {
  type        = string
  description = "CIDR da subnet privada AZ-B (obrigatória para db_subnet_group)."
}

variable "availability_zone_a" {
  type        = string
  description = "AZ da subnet pública e subnet privada A."
}

variable "availability_zone_b" {
  type        = string
  description = "AZ da subnet privada B."
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR autorizado para SSH na EC2. Restrinja ao seu IP /32."
}

# TODO: Forneça ssh_allowed_cidr via terraform.tfvars — use seu IP /32 (curl checkip.amazonaws.com).
