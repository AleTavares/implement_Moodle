# =============================================================================
# Outputs raiz — valores exportados após terraform apply
# Referenciados pela rubrica: ec2_public_dns, rds_endpoint, vpc_id
# =============================================================================

output "ec2_public_dns" {
  description = "DNS público da instância EC2. Use para acessar o Moodle: http://<ec2_public_dns>"
  value       = module.compute.ec2_public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2."
  value       = module.compute.ec2_public_ip
}

output "rds_endpoint" {
  description = "Endpoint completo do RDS no formato host:porta."
  value       = module.database.rds_endpoint
}

output "rds_host" {
  description = "Hostname do RDS sem a porta (usado pelo Moodle como MOODLE_DATABASE_HOST)."
  value       = module.database.rds_host
}

output "rds_port" {
  description = "Porta do RDS (5432 para PostgreSQL)."
  value       = module.database.rds_port
}

output "vpc_id" {
  description = "ID da VPC provisionada."
  value       = module.networking.vpc_id
}

output "health_check_command" {
  description = "Comando pronto para validar o Moodle após o deploy."
  value       = "bash scripts/health-check.sh http://${module.compute.ec2_public_dns}"
}

# TODO: Após o apply, valide cada output com: terraform output <nome>
