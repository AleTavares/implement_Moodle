output "vpc_id" {
  description = "ID da VPC criada."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública (onde a EC2 é provisionada)."
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "Lista de IDs das subnets privadas (usada pelo db_subnet_group)."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "sg_ec2_id" {
  description = "ID do Security Group da EC2."
  value       = aws_security_group.ec2.id
}

output "sg_rds_id" {
  description = "ID do Security Group do RDS."
  value       = aws_security_group.rds.id
}

# TODO: Confirme vpc_id, public_subnet_id e private_subnet_ids com: terraform output -json
