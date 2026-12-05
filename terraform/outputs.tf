# =============================================================================
# Outputs Terraform — Valores exportados do provisionamento
# =============================================================================

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (para acessar o Moodle via navegador)"
  value       = module.compute.ec2_public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2"
  value       = module.compute.ec2_public_ip
}

output "rds_endpoint" {
  description = "Endpoint do banco de dados RDS PostgreSQL"
  value       = module.database.rds_endpoint
  sensitive   = true
}

output "rds_address" {
  description = "Endereço do banco de dados RDS"
  value       = module.database.rds_address
}

output "vpc_id" {
  description = "ID da VPC criada"
  value       = module.networking.vpc_id
}

output "availability_zones" {
  description = "Zonas de disponibilidade usadas na VPC"
  value       = module.networking.availability_zones
}
