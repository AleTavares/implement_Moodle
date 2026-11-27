# Outputs do módulo networking (consumidos pelos módulos compute e database)
# TODO: Expor o ID da route table pública caso outros módulos precisem associar subnets

output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública (EC2)"
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (RDS subnet group)"
  value       = aws_subnet.private[*].id
}

output "ec2_security_group_id" {
  description = "ID do security group da EC2"
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do security group do RDS"
  value       = aws_security_group.rds.id
}
