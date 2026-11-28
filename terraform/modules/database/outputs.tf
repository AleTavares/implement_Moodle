output "rds_endpoint" {
  description = "Endpoint completo do RDS no formato host:porta."
  value       = aws_db_instance.main.endpoint
}

output "rds_host" {
  # O endpoint do RDS vem como "host:5432". Separamos o host para o Moodle.
  description = "Hostname do RDS sem a porta (MOODLE_DATABASE_HOST)."
  value       = split(":", aws_db_instance.main.endpoint)[0]
}

output "rds_port" {
  description = "Porta do RDS (5432 para PostgreSQL)."
  value       = aws_db_instance.main.port
}

# TODO: rds_host é passado para o módulo compute como MOODLE_DATABASE_HOST no user_data.sh.
