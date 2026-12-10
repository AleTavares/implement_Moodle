output "db_endpoint" {
  description = "Hostname of the RDS instance (host only, without port)."
  value       = aws_db_instance.moodle.address
  sensitive   = false
}

output "db_port" {
  description = "Port on which the RDS instance is listening (5432 for PostgreSQL)."
  value       = aws_db_instance.moodle.port
  sensitive   = false
}

# TODO: adicione recursos ou variáveis opcionais aqui
