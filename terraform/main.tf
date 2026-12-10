# =============================================================================
# main.tf — Root module: instancia os módulos networking, database e compute
# =============================================================================

# TODO: Configure um backend remoto (ex.: S3 + DynamoDB) para armazenar o
# state do Terraform de forma compartilhada e com lock de estado. Exemplo:
#
# terraform {
#   backend "s3" {
#     bucket         = "meu-bucket-tfstate"
#     key            = "moodle/terraform.tfstate"
#     region         = "us-east-1"
#     dynamodb_table = "meu-lock-table"
#   }
# }

module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  vpc_cidr         = var.vpc_cidr
  ssh_allowed_cidr = var.ssh_allowed_cidr
}

module "database" {
  source = "./modules/database"

  project_name       = var.project_name
  private_subnet_ids = module.networking.private_subnet_ids
  sg_rds_id          = module.networking.sg_rds_id
  db_username        = var.db_username
  db_password        = var.db_password
  db_name            = var.db_name
}

module "compute" {
  source = "./modules/compute"

  project_name     = var.project_name
  public_subnet_id = module.networking.public_subnet_id
  sg_ec2_id        = module.networking.sg_ec2_id
  ec2_public_key   = var.ec2_public_key
  db_host          = module.database.rds_endpoint
  db_port          = module.database.rds_port
  db_name          = module.database.db_name
  db_username      = var.db_username
  db_password      = var.db_password
  moodle_username  = var.moodle_username
  moodle_password  = var.moodle_password
  moodle_site_name = var.moodle_site_name
  repository_url   = var.repository_url
  repository_ref   = var.repository_ref
}
