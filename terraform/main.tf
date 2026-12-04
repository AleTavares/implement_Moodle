# Módulo raiz: liga os três módulos (design.md, seção 5).
# TODO: migrar o estado para backend remoto (S3 e DynamoDB); fora do escopo do Lab (R8).

module "networking" {
  source = "./modules/networking"

  name_prefix      = var.name_prefix
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  name_prefix           = var.name_prefix
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.networking.rds_security_group_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}

module "compute" {
  source = "./modules/compute"

  name_prefix           = var.name_prefix
  subnet_id             = module.networking.public_subnet_ids[0]
  security_group_id     = module.networking.ec2_security_group_id
  key_name              = var.key_name
  root_volume_size      = var.root_volume_size
  db_host               = module.database.address
  db_port               = module.database.port
  db_name               = module.database.db_name
  db_username           = module.database.db_username
  db_password           = var.db_password
  moodle_admin_user     = var.moodle_admin_user
  moodle_admin_email    = var.moodle_admin_email
  moodle_admin_password = var.moodle_admin_password
  repo_url              = var.repo_url
  repo_ref              = var.repo_ref
}
