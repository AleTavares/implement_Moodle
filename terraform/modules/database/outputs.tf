output "rds_endpoint" {
  description = "Endpoint completo do RDS (endereco:porta)."
  value       = aws_db_instance.this.endpoint
}

output "rds_address" {
  description = "Endereco do RDS sem porta."
  value       = aws_db_instance.this.address
}

output "rds_port" {
  description = "Porta do RDS."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nome do banco de dados."
  value       = var.db_name
}

output "db_subnet_group_name" {
  description = "Nome do DB subnet group."
  value       = aws_db_subnet_group.this.name
}

# TODO: repassar endpoint ao modulo compute na integracao (tarefa 6).
