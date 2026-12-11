# Outputs do módulo database (consumidos pelo módulo compute)
# TODO: Expor o ARN do RDS caso seja necessário para monitoramento

output "rds_endpoint" {
  description = "Hostname do RDS (sem a porta)"
  value       = aws_db_instance.moodle.address
}

output "rds_port" {
  description = "Porta do PostgreSQL"
  value       = aws_db_instance.moodle.port
}
