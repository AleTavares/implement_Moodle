# TODO: em produção, considerar expor o ID do Internet Gateway como output para facilitar auditoria de rotas.

output "vpc_id" {
  description = "ID da VPC provisionada."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública (us-east-1a) onde a EC2 será provisionada."
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (us-east-1a e us-east-1b) usadas pelo subnet group do RDS."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_security_group_id" {
  description = "ID do Security Group da instância EC2 (portas 80 e 22)."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do Security Group do RDS PostgreSQL (porta 5432, acesso restrito ao SG da EC2)."
  value       = aws_security_group.rds.id
}
