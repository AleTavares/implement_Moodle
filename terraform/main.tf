provider "aws" {
  region = var.aws_region
}

module "networking" {
  source           = "./modules/networking"
  project_name     = var.project_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source             = "./modules/database"
  project_name       = var.project_name
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnet_ids
  rds_sg_id          = module.networking.rds_sg_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
}

module "compute" {
  source           = "./modules/compute"
  project_name     = var.project_name
  instance_type    = var.ec2_instance_type
  public_subnet_id = module.networking.public_subnet_id
  ec2_sg_id        = module.networking.ec2_sg_id
  ec2_public_key   = var.ec2_public_key
  rds_endpoint     = module.database.db_endpoint
  rds_port         = module.database.db_port
  db_name          = var.db_name
  db_username      = var.db_username
  db_password      = var.db_password
}

# TODO: adicione recursos ou variáveis opcionais aqui
