variable "project_name" {
  type        = string
  description = "Prefix used to name all networking resources."
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block for the VPC."
}

variable "public_subnet_cidr" {
  type        = string
  default     = "10.0.1.0/24"
  description = "CIDR block for the public subnet (us-east-1a)."
}

variable "private_subnet_cidr_a" {
  type        = string
  default     = "10.0.2.0/24"
  description = "CIDR block for private subnet A (us-east-1a)."
}

variable "private_subnet_cidr_b" {
  type        = string
  default     = "10.0.3.0/24"
  description = "CIDR block for private subnet B (us-east-1b)."
}

variable "az_a" {
  type        = string
  default     = "us-east-1a"
  description = "Primary availability zone for the public subnet and private subnet A."
}

variable "az_b" {
  type        = string
  default     = "us-east-1b"
  description = "Secondary availability zone for private subnet B (required for the RDS subnet group)."
}

variable "ssh_allowed_cidr" {
  type        = string
  description = "CIDR block allowed to reach the EC2 instance on port 22. Use a specific IP range, not 0.0.0.0/0."
}

# TODO: adicione recursos ou variáveis opcionais aqui
