# =============================================================================
# Raiz Terraform — Moodle Docker AWS Challenge
# Instancia os três módulos na ordem de dependência:
#   1. networking  (sem dependências)
#   2. database    (depende de networking: subnets privadas + SG RDS)
#   3. compute     (depende de networking + database: subnet pública, SG EC2, host RDS)
# =============================================================================

module "networking" {
  source = "./modules/networking"

  project_name          = var.project_name
  vpc_cidr              = var.vpc_cidr
  public_subnet_cidr    = var.public_subnet_cidr
  private_subnet_cidr_a = var.private_subnet_cidr_a
  private_subnet_cidr_b = var.private_subnet_cidr_b
  availability_zone_a   = var.availability_zone_a
  availability_zone_b   = var.availability_zone_b
  ssh_allowed_cidr      = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  project_name         = var.project_name
  private_subnet_ids   = module.networking.private_subnet_ids
  sg_rds_id            = module.networking.sg_rds_id
  db_name              = var.db_name
  db_username          = var.db_username
  db_password          = var.db_password
  db_instance_class    = var.db_instance_class
  db_allocated_storage = var.db_allocated_storage
}

module "compute" {
  source = "./modules/compute"

  project_name                   = var.project_name
  public_subnet_id               = module.networking.public_subnet_id
  sg_ec2_id                      = module.networking.sg_ec2_id
  ec2_instance_type              = var.ec2_instance_type
  ec2_public_key                 = var.ec2_public_key
  ec2_root_volume_size           = var.ec2_root_volume_size
  rds_host                       = module.database.rds_host
  rds_port                       = module.database.rds_port
  db_name                        = var.db_name
  db_username                    = var.db_username
  ssm_db_password_name           = var.ssm_db_password_name
  ssm_moodle_admin_password_name = var.ssm_moodle_admin_password_name
  moodle_admin_user              = var.moodle_admin_user
  moodle_site_name               = var.moodle_site_name
}

# TODO: Após o apply, registre os outputs (ec2_public_dns, rds_endpoint, vpc_id) no diário da spec.
