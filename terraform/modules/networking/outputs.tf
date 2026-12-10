output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID of the public subnet."
  value       = aws_subnet.public.id
}

output "private_subnet_ids" {
  description = "List of private subnet IDs (private_a and private_b) used by the RDS subnet group."
  value       = [aws_subnet.private_a.id, aws_subnet.private_b.id]
}

output "ec2_sg_id" {
  description = "ID of the EC2 security group."
  value       = aws_security_group.ec2.id
}

output "rds_sg_id" {
  description = "ID of the RDS security group."
  value       = aws_security_group.rds.id
}

# TODO: adicione recursos ou variáveis opcionais aqui
