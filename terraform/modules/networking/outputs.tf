# Outputs do módulo networking.
# TODO: o RDS só é acessível a partir da EC2 (R3.4); a administração do banco exige passar pela EC2, sem bastion nem acesso direto.

output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas, na ordem das zonas de disponibilidade."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas, na ordem das zonas de disponibilidade."
  value       = aws_subnet.private[*].id
}

output "ec2_security_group_id" {
  description = "ID do Security Group da EC2 (sg-app)."
  value       = aws_security_group.app.id
}

output "rds_security_group_id" {
  description = "ID do Security Group do RDS (sg-db)."
  value       = aws_security_group.db.id
}
