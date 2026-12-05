module "networking" {
  source = "./modules/networking"

  project_name     = var.project_name
  vpc_cidr         = var.vpc_cidr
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
  aws_region            = var.aws_region
  instance_type         = var.ec2_instance_type
  public_subnet_id      = module.networking.public_subnet_id
  security_group_id     = module.networking.ec2_security_group_id
  db_host               = module.database.rds_address
  db_port               = module.database.rds_port
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
  moodle_admin_password = var.moodle_admin_password
  ec2_public_key        = var.ec2_public_key
  github_repo_url       = var.github_repo_url
}

output "moodle_url" {
  description = "EndereÃ§o HTTP da aplicaÃ§Ã£o Moodle"
  value       = "http://${module.compute.ec2_public_dns}"
}

output "ec2_public_dns" {
  value = module.compute.ec2_public_dns
}

output "rds_endpoint" {
  value = module.database.rds_endpoint
}

output "public_ip" {
  description = "IP publico da instancia EC2"
  value       = module.compute.public_ip
}

output "public_dns" {
  description = "DNS publico da instancia EC2"
  value       = module.compute.public_dns
}


output "vpc_id" {
  description = "ID da VPC criada para o Moodle"
  value       = module.networking.vpc_id
}
