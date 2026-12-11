output "rds_endpoint" {
  description = "Endpoint host:porta."
  value       = aws_db_instance.this.endpoint
}

output "rds_address" {
  description = "Hostname do RDS."
  value       = aws_db_instance.this.address
}

output "rds_port" {
  description = "Porta do RDS."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nome do banco do Moodle."
  value       = aws_db_instance.this.db_name
}

output "db_username" {
  description = "Usuário master do banco."
  value       = aws_db_instance.this.username
}

output "db_password" {
  description = "Senha master do banco (consumida pelo módulo compute)."
  value       = var.db_password
  sensitive   = true
}
