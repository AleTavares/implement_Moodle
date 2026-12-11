# Outputs raiz
# TODO: Adicionar output com a URL HTTPS quando houver domínio/certificado (fora do Learn Lab)

output "vpc_id" {
  description = "ID da VPC do Moodle"
  value       = module.networking.vpc_id
}

output "public_subnet_id" {
  description = "Subnet pública onde a EC2 é criada"
  value       = module.networking.public_subnet_id
}

output "private_subnet_ids" {
  description = "Subnets privadas (2 AZs) do RDS"
  value       = module.networking.private_subnet_ids
}

output "ec2_public_dns" {
  description = "DNS público da EC2"
  value       = module.compute.ec2_public_dns
}

output "moodle_url" {
  description = "URL do Moodle"
  value       = "http://${module.compute.ec2_public_dns}"
}

output "rds_endpoint" {
  description = "Endpoint privado do RDS"
  value       = module.database.rds_endpoint
}
