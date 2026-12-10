variable "aws_region" {
  description = "AWS region where all resources will be provisioned."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Prefix used to name all AWS resources created by this configuration."
  type        = string
}

variable "ec2_instance_type" {
  description = "EC2 instance type for the Moodle server."
  type        = string
  default     = "t3.medium"
}

variable "ec2_public_key" {
  description = "Contents of the SSH public key to be installed on the EC2 instance for access."
  type        = string
}

variable "ssh_allowed_cidr" {
  description = "CIDR block permitted to reach the EC2 instance on SSH port 22. Must not be 0.0.0.0/0."
  type        = string
}

variable "db_name" {
  description = "Name of the PostgreSQL database created on the RDS instance."
  type        = string
}

variable "db_username" {
  description = "Master username for the RDS PostgreSQL instance."
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "Master password for the RDS PostgreSQL instance."
  type        = string
  sensitive   = true
}

# TODO: adicione recursos ou variáveis opcionais aqui
