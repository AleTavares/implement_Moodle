output "vpc_id" {
  description = "ID da VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr_block" {
  description = "CIDR block da VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas."
  value       = aws_subnet.public[*].id
}

output "public_subnet_arns" {
  description = "ARNs das subnets públicas."
  value       = aws_subnet.public[*].arn
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas."
  value       = aws_subnet.private[*].id
}

output "internet_gateway_id" {
  description = "ID do Internet Gateway."
  value       = aws_internet_gateway.this.id
}

output "public_route_table_id" {
  description = "ID da route table pública."
  value       = aws_route_table.public.id
}

output "ec2_security_group_id" {
  description = "ID do security group da EC2."
  value       = aws_security_group.ec2.id
}

output "rds_security_group_id" {
  description = "ID do security group do RDS."
  value       = aws_security_group.rds.id
}

# TODO: adicionar outputs adicionais quando compute e database forem integrados.
