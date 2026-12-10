# =============================================================================
# Módulo Networking — Outputs
# =============================================================================

output "vpc_id" {
  description = "ID da VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_id" {
  description = "ID da subnet pública (para EC2)"
  value       = aws_subnet.public.id
}

output "private_subnet_id_az1" {
  description = "ID da subnet privada AZ-A (para RDS)"
  value       = aws_subnet.private_a.id
}

output "private_subnet_id_az2" {
  description = "ID da subnet privada AZ-B (para RDS)"
  value       = aws_subnet.private_b.id
}

output "ec2_security_group_id" {
  description = "ID do security group da EC2"
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do security group do RDS"
  value       = aws_security_group.rds.id
}

output "availability_zones" {
  description = "List of availability zones usadas"
  value       = [var.availability_zone, var.availability_zone_2]
}
