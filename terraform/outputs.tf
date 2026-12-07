# TODO: Adicionar output ec2_public_dns (value = module.compute.ec2_public_dns) na spec terraform-compute.

output "vpc_id" {
  description = "ID da VPC provisionada."
  value       = module.networking.vpc_id
  sensitive   = false
}

output "rds_endpoint" {
  description = "Endpoint do RDS PostgreSQL (hostname sem porta)."
  value       = module.database.rds_endpoint
  sensitive   = false
}
