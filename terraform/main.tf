# TODO:
module "networking" {
  source           = "./modules/networking"
  project_name     = var.project_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source                = "./modules/database"
  project_name          = var.project_name
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.networking.rds_security_group_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}

module "compute" {
  source                = "./modules/compute"
  project_name          = var.project_name
  public_subnet_id      = module.networking.public_subnet_id
  ec2_security_group_id = module.networking.ec2_security_group_id
  ec2_public_key        = var.ec2_public_key
  instance_type         = var.ec2_instance_type
  db_host               = split(":", module.database.endpoint)[0]
  db_port               = module.database.port
  db_name               = module.database.db_name
  db_user               = module.database.username
  db_password           = var.db_password
}
