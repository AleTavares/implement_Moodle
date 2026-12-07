# TODO: em produção, considerar marcar rds_endpoint como sensitive se o hostname
# não puder ser exposto em logs de CI.

output "rds_endpoint" {
  value       = aws_db_instance.moodle.address
  description = "Hostname do RDS PostgreSQL sem porta (usado pelo user_data do módulo compute)."
}

output "rds_port" {
  value       = aws_db_instance.moodle.port
  description = "Porta do RDS PostgreSQL (padrão 5432, obtida dinamicamente da instância)."
}
