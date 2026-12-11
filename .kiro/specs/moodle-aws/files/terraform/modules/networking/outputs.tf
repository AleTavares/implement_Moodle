output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "public_subnet_id" {
  description = "ID da subnet pública."
  value       = aws_subnet.public.id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas (2 AZs)."
  value       = [aws_subnet.public.id, aws_subnet.public_b.id]
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (2 AZs)."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_security_group_id" {
  description = "ID do SG da EC2."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do SG do RDS."
  value       = aws_security_group.rds.id
}
