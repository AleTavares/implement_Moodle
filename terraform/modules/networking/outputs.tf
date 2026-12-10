# =============================================================================
# modules/networking/outputs.tf — Outputs do módulo de networking
# =============================================================================

# TODO: Exporte IDs adicionais (ex.: route table IDs) se outros módulos ou
# pipelines de CI/CD precisarem referenciar recursos de rede diretamente.

output "vpc_id" {
  description = "ID da VPC criada."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública."
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "Lista com os IDs das subnets privadas (us-east-1a e us-east-1b)."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "sg_ec2_id" {
  description = "ID do Security Group da instância EC2."
  value       = aws_security_group.ec2.id
}

output "sg_rds_id" {
  description = "ID do Security Group do RDS."
  value       = aws_security_group.rds.id
}
