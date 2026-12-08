# =============================================================================
# Módulo networking — outputs consumidos pelos módulos compute e database
#
# TODO: Adicione output "private_route_table_id" caso precise associar
#       subnets privadas a uma NAT Gateway no futuro.
# =============================================================================

output "vpc_id" {
  description = "ID da VPC principal."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública onde a EC2 será provisionada."
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "Lista com os IDs das duas subnets privadas (AZ-A e AZ-B) usadas pelo subnet group do RDS."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_security_group_id" {
  description = "ID do Security Group da EC2 (portas 80 e 22)."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do Security Group do RDS (porta 5432 restrita ao SG da EC2)."
  value       = aws_security_group.rds.id
}
