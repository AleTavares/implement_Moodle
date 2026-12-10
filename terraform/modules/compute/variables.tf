variable "project_name" {
  type        = string
  description = "Prefix used to name all resources in this module."
}

variable "instance_type" {
  type        = string
  default     = "t3.medium"
  description = "EC2 instance type for the Moodle server."
}

variable "public_subnet_id" {
  type        = string
  description = "ID of the public subnet where the EC2 instance will be launched."
}

variable "ec2_sg_id" {
  type        = string
  description = "ID of the Security Group to attach to the EC2 instance."
}

variable "ec2_public_key" {
  type        = string
  description = "Contents of the SSH public key to register as an EC2 key pair."
}

variable "rds_endpoint" {
  type        = string
  description = "RDS instance endpoint (host address) used to configure Moodle's database connection."
}

variable "rds_port" {
  type        = number
  default     = 5432
  description = "TCP port on which the RDS instance is listening."
}

variable "db_name" {
  type        = string
  description = "Name of the PostgreSQL database that Moodle will use."
}

variable "db_username" {
  type        = string
  description = "Master username for the RDS PostgreSQL database."
}

variable "db_password" {
  type        = string
  sensitive   = true
  description = "Master password for the RDS PostgreSQL database."
}

# TODO: adicione recursos ou variáveis opcionais aqui
