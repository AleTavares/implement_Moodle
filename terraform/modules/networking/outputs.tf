# TODO: Adicione outputs de route table IDs se precisar associar subnets extras

output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet publica (EC2)"
  value       = aws_subnet.public.id
}

output "private_subnet_az1_id" {
  description = "ID da subnet privada AZ-A (RDS primaria)"
  value       = aws_subnet.private_az1.id
}

output "private_subnet_az2_id" {
  description = "ID da subnet privada AZ-B (subnet group RDS)"
  value       = aws_subnet.private_az2.id
}

output "security_group_ec2_id" {
  description = "ID do Security Group da EC2"
  value       = aws_security_group.ec2.id
}

output "security_group_rds_id" {
  description = "ID do Security Group do RDS"
  value       = aws_security_group.rds.id
}
