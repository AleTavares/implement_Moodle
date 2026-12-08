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
