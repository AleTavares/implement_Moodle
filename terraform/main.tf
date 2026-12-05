# =============================================================================
# Main.tf — Instância dos Módulos Terraform
# =============================================================================

# -----------------------------------------------------------------------------
# Módulo de Networking — Cria VPC, subnets, security groups e infraestrutura
# -----------------------------------------------------------------------------

module "networking" {
  source = "./modules/networking"

  environment         = var.environment
  vpc_cidr            = "10.0.0.0/16"
  public_cidr         = "10.0.1.0/24"
  private_cidr_az1    = "10.0.2.0/24"
  private_cidr_az2    = "10.0.3.0/24"
  availability_zone   = "${var.aws_region}a"
  availability_zone_2 = "${var.aws_region}b"
  ssh_cidr            = var.ssh_allowed_cidr
}

# -----------------------------------------------------------------------------
# Módulo de Compute — Cria instância EC2 com Docker e Moodle
# -----------------------------------------------------------------------------

module "compute" {
  source = "./modules/compute"

  environment           = var.environment
  instance_type         = var.instance_type
  key_name              = var.key_name
  public_key            = var.public_key
  subnet_id             = module.networking.public_subnet_id
  vpc_security_group_id = module.networking.ec2_security_group_id
  db_security_group_id  = module.networking.rds_security_group_id
  region                = var.aws_region
  db_endpoint           = module.database.rds_address
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
  admin_password        = var.admin_password
}

# -----------------------------------------------------------------------------
# Módulo de Database — Cria RDS PostgreSQL e subnet group
# -----------------------------------------------------------------------------

module "database" {
  source = "./modules/database"

  environment           = var.environment
  db_name               = var.db_name
  db_username           = var.db_username
  db_password           = var.db_password
  instance_class        = var.db_instance_class
  allocated_storage     = var.allocated_storage
  vpc_security_group_id = module.networking.rds_security_group_id
  subnet_ids            = [module.networking.private_subnet_id_az1, module.networking.private_subnet_id_az2]
}
