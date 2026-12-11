# Composição dos módulos: networking -> database -> compute

module "networking" {
  source = "./modules/networking"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidr   = var.public_subnet_cidr
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  ssh_allowed_cidr     = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  project_name       = var.project_name
  private_subnet_ids = module.networking.private_subnet_ids
  rds_security_group = module.networking.rds_security_group_id
  db_name            = var.db_name
  db_username        = var.db_username
  db_password        = var.db_password
}

# TODO: Adicionar backend remoto S3 + DynamoDB (lock) para o state
module "compute" {
  source = "./modules/compute"

  project_name          = var.project_name
  public_subnet_id      = module.networking.public_subnet_id
  ec2_security_group    = module.networking.ec2_security_group_id
  instance_type         = var.instance_type
  ec2_public_key        = var.ec2_public_key
  repo_url              = var.repo_url
  rds_endpoint          = module.database.rds_endpoint
  rds_port              = module.database.rds_port
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
  moodle_admin_password = var.moodle_admin_password
}
