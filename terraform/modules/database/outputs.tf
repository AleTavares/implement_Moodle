# Outputs do módulo database: host, porta, nome do banco, usuário e senha (sensitive).
# TODO: o output db_password é sensitive, mas continua em texto no tfstate local (R15); remover se a prova deixar de exigi-lo.

output "endpoint" {
  description = "Endpoint do RDS no formato host:porta."
  value       = aws_db_instance.this.endpoint
}

output "address" {
  description = "Host (DNS) do RDS."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Porta do RDS."
  value       = aws_db_instance.this.port
}

output "db_name" {
  description = "Nome do banco de dados."
  value       = aws_db_instance.this.db_name
}

output "db_username" {
  description = "Usuário administrador do banco."
  value       = aws_db_instance.this.username
}

output "db_password" {
  description = "Senha do banco (sensitive)."
  value       = var.db_password
  sensitive   = true
}
