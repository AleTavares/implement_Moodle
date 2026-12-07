# TODO: Em produção, configurar backend remoto S3 com DynamoDB para lock de estado.
# Exemplo:
#   terraform {
#     backend "s3" {
#       bucket         = "moodle-tfstate"
#       key            = "terraform.tfstate"
#       region         = "us-east-1"
#       dynamodb_table = "moodle-tfstate-lock"
#     }
#   }

module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  aws_region       = var.aws_region
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  project_name          = var.project_name
  db_username           = var.db_username
  db_password           = var.db_password
  db_name               = var.db_name
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.networking.rds_security_group_id
}

module "compute" {
  source = "./modules/compute"

  project_name = var.project_name
  aws_region   = var.aws_region
}
