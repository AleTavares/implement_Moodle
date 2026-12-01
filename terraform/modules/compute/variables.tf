# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.
variable "project_name" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "instance_type" {
  type = string
}

variable "public_subnet_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "db_host" {
  type = string
}

variable "db_port" {
  type = number
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "moodle_admin_password" {
  type      = string
  sensitive = true
}

variable "ec2_public_key" {
  type      = string
  sensitive = true
}

variable "github_repo_url" {
  type = string
}
