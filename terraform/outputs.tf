# =============================================================================
# Outputs raiz — valores exportados após terraform apply
# Use: terraform output ec2_public_dns
#
# TODO: Adicione outputs extras conforme necessário (ex.: rds_port, db_username).
# =============================================================================

output "vpc_id" {
  description = "ID da VPC provisionada pelo módulo networking."
  value       = module.networking.vpc_id
}

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (use para acessar o Moodle e rodar o health-check)."
  value       = module.compute.public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2."
  value       = module.compute.public_ip
}

output "ec2_instance_id" {
  description = "ID da instância EC2."
  value       = module.compute.instance_id
}

output "rds_endpoint" {
  description = "Endpoint de conexão do RDS PostgreSQL (host, sem porta)."
  value       = module.database.rds_endpoint
}

output "db_name" {
  description = "Nome do banco de dados PostgreSQL no RDS."
  value       = module.database.db_name
}
