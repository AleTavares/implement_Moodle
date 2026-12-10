output "vpc_id" {
  description = "ID da VPC criada."
  value       = module.networking.vpc_id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas."
  value       = module.networking.public_subnet_ids
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (usadas pelo subnet group do RDS)."
  value       = module.networking.private_subnet_ids
}

output "ec2_security_group_id" {
  description = "ID do security group da EC2."
  value       = module.networking.ec2_security_group_id
}

output "rds_security_group_id" {
  description = "ID do security group do RDS."
  value       = module.networking.rds_security_group_id
}

output "rds_endpoint" {
  description = "Endpoint do RDS (endereço:porta)."
  value       = module.database.rds_endpoint
}

output "rds_address" {
  description = "Endereço do RDS sem porta."
  value       = module.database.rds_address
}

output "rds_port" {
  description = "Porta do RDS."
  value       = module.database.rds_port
}

output "ec2_instance_id" {
  description = "ID da instância EC2."
  value       = module.compute.ec2_instance_id
}

output "ec2_public_ip" {
  description = "IP público da instância EC2."
  value       = module.compute.ec2_public_ip
}

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (endpoint do Moodle)."
  value       = module.compute.ec2_public_dns
}

