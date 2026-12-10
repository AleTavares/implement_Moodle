# =============================================================================
# modules/database/outputs.tf — Outputs do módulo de banco de dados
# =============================================================================

# TODO: Exporte o ARN da instância RDS se precisar referenciar o recurso em
# políticas IAM ou em outros módulos Terraform.

output "rds_endpoint" {
  description = "Endereço (hostname) do endpoint da instância RDS PostgreSQL."
  value       = aws_db_instance.main.address
}

output "rds_port" {
  description = "Porta de conexão da instância RDS PostgreSQL."
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Nome do banco de dados criado na instância RDS."
  value       = aws_db_instance.main.db_name
}
