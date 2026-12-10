variable "project_name" {
  type        = string
  description = "Prefix used to name all resources in this module."
}

variable "vpc_id" {
  type        = string
  description = "ID of the VPC in which the RDS instance will be placed."
}

variable "private_subnet_ids" {
  type        = list(string)
  description = "List of private subnet IDs (must span at least 2 AZs) for the DB subnet group."
}

variable "rds_sg_id" {
  type        = string
  description = "ID of the RDS security group (created in the networking module) to attach to the DB instance."
}

variable "db_name" {
  type        = string
  description = "Name of the initial database to create on the RDS instance."
}

variable "db_username" {
  type        = string
  sensitive   = true
  description = "Master username for the RDS PostgreSQL instance."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Master password for the RDS PostgreSQL instance."
}

# TODO: adicione recursos ou variáveis opcionais aqui
