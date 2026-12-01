# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.
output "rds_address" {
  value = aws_db_instance.main.address
}

output "rds_endpoint" {
  value = aws_db_instance.main.endpoint
}

output "rds_port" {
  value = aws_db_instance.main.port
}

