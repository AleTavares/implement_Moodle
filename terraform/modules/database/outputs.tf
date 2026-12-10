# =============================================================================
# Módulo Database — Outputs
# =============================================================================

output "rds_endpoint" {
  description = "Endpoint do RDS (para conexão do Moodle)"
  value       = aws_db_instance.main.endpoint
  sensitive   = true
}

output "rds_address" {
  description = "Endereço do RDS"
  value       = aws_db_instance.main.address
}

output "rds_db_name" {
  description = "Nome do banco de dados"
  value       = aws_db_instance.main.db_name
}

output "db_subnet_group_name" {
  description = "Nome do DB subnet group"
  value       = aws_db_subnet_group.main.name
}
