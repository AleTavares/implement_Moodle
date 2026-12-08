# TODO: Adicione output db_port separado se necessário para outros módulos

output "db_address" {
  description = "Hostname do RDS (sem porta) — usado pelo Moodle para conexao"
  value       = aws_db_instance.main.address
}

output "db_port" {
  description = "Porta do RDS"
  value       = aws_db_instance.main.port
}
