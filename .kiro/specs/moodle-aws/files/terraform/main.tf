# Rede: VPC, subnets, IGW, route table e security groups
module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

# Banco: RDS PostgreSQL 15 nas subnets privadas
module "database" {
  source = "./modules/database"

  project_name          = var.project_name
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.networking.rds_security_group_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}

# Computação: EC2 com Docker + Moodle; consome os parâmetros de conexão expostos
# pelos outputs do módulo database (por isso o RDS é criado antes)
module "compute" {
  source = "./modules/compute"

  project_name              = var.project_name
  instance_type             = var.ec2_instance_type
  lab_instance_profile_name = var.lab_instance_profile_name
  public_subnet_id          = module.networking.public_subnet_ids[0]
  ec2_security_group_id     = module.networking.ec2_security_group_id
  ec2_public_key            = var.ec2_public_key
  db_host                   = module.database.rds_address
  db_name                   = module.database.db_name
  db_username               = module.database.db_username
  db_password               = module.database.db_password
  moodle_admin_password     = var.moodle_admin_password
}
