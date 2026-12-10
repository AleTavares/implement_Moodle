# =============================================================================
# outputs.tf — Outputs do root module
# =============================================================================

# TODO: Adicione outputs extras conforme necessário, como o endpoint do RDS
# formatado ou o ID da subnet pública, para facilitar integrações externas.

output "ec2_public_dns" {
  description = "DNS público da instância EC2 onde o Moodle está hospedado."
  value       = module.compute.ec2_public_dns
}

output "rds_endpoint" {
  description = "Endpoint do banco de dados RDS PostgreSQL."
  value       = module.database.rds_endpoint
}

output "vpc_id" {
  description = "ID da VPC criada pelo módulo de networking."
  value       = module.networking.vpc_id
}
