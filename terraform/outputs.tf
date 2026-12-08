# TODO: Adicione mais outputs conforme novos módulos forem criados (ex: RDS port, SG IDs)

output "instance_public_dns" {
  description = "DNS publico da EC2 — URL de acesso ao Moodle: http://<dns>"
  value       = module.compute.instance_public_dns
}

output "rds_endpoint" {
  description = "Endpoint do RDS PostgreSQL (hostname)"
  value       = module.database.db_address
}

output "vpc_id" {
  description = "ID da VPC provisionada"
  value       = module.networking.vpc_id
}

output "ec2_public_dns" {
  description = "DNS publico da EC2 (alias de instance_public_dns) — URL de acesso ao Moodle: http://<dns>"
  value       = module.compute.instance_public_dns
}
