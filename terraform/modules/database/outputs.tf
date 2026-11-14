# =============================================================================
# Módulo database — outputs
#
# TODO: Adicione output "rds_port" caso o módulo compute precise da porta
#       de forma explícita sem depender do default 5432.
# =============================================================================

# Alias semântico pedido na Fase 4; usado também em docs/architecture-design.md.
output "db_endpoint" {
  description = "Endpoint de conexão do RDS PostgreSQL (host sem porta)."
  value       = aws_db_instance.moodle.address
}

output "db_name" {
  description = "Nome do banco de dados PostgreSQL criado na instância RDS."
  value       = aws_db_instance.moodle.db_name
}

output "db_username" {
  description = "Usuário administrador do banco de dados RDS."
  value       = aws_db_instance.moodle.username
  sensitive   = true
}

# Mantidos para compatibilidade com o root module e o módulo compute,
# que referenciam module.database.rds_endpoint e module.database.rds_port.
output "rds_endpoint" {
  description = "Alias de db_endpoint — endpoint do RDS sem porta."
  value       = aws_db_instance.moodle.address
}

output "rds_port" {
  description = "Porta de conexão do RDS PostgreSQL."
  value       = aws_db_instance.moodle.port
}
