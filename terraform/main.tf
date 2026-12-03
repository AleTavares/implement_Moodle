# TODO: Se precisar de um backend remoto (ex: S3), adicione um bloco backend{} ao versions.tf

module "networking" {
  source = "./modules/networking"

  allowed_ssh_cidr = var.allowed_ssh_cidr
}

module "database" {
  source = "./modules/database"

  vpc_id                = module.networking.vpc_id
  private_subnet_az1_id = module.networking.private_subnet_az1_id
  private_subnet_az2_id = module.networking.private_subnet_az2_id
  security_group_id     = module.networking.security_group_rds_id

  db_name     = var.db_name
  db_username = var.db_username
  db_password = var.db_password
}

module "compute" {
  source = "./modules/compute"

  subnet_id         = module.networking.public_subnet_id
  security_group_id = module.networking.security_group_ec2_id

  public_key_material = var.public_key_material

  db_host     = module.database.db_address
  db_port     = tostring(module.database.db_port)
  db_name     = var.db_name
  db_user     = var.db_username
  db_password = var.db_password

  moodle_admin_password = var.moodle_admin_password
}
