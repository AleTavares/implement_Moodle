# =============================================================================
# Root module — Moodle Docker AWS Challenge
# Instancia os três módulos na ordem: networking → database → compute.
# As dependências são resolvidas automaticamente pelas referências de output.
# =============================================================================

# TODO: Configure um backend remoto (S3 + DynamoDB) para trabalho em equipe.
# Consulte terraform/backend.tf.example após criá-lo a partir do guia em
# docs/terraform-guide.md, seção 5.

module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  project_name          = var.project_name
  private_subnet_ids    = module.networking.private_subnet_ids
  rds_security_group_id = module.networking.rds_security_group_id
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
}

module "compute" {
  source = "./modules/compute"

  project_name          = var.project_name
  public_subnet_id      = module.networking.public_subnet_id
  ec2_security_group_id = module.networking.ec2_security_group_id
  ec2_instance_type     = var.ec2_instance_type
  public_key            = var.ec2_public_key
  db_host               = module.database.rds_endpoint
  db_port               = module.database.rds_port
  db_name               = var.db_name
  db_user               = var.db_username
  db_password           = var.db_password
  moodle_admin_pass     = var.moodle_admin_pass
}
