output "ec2_public_dns" {
  description = "DNS público da EC2 (acesse http://<valor>)."
  value       = module.compute.public_dns
}

output "ec2_public_ip" {
  description = "IP público da EC2."
  value       = module.compute.public_ip
}

output "rds_endpoint" {
  description = "Endpoint do RDS (host:porta)."
  value       = module.database.rds_endpoint
}

output "vpc_id" {
  description = "ID da VPC criada."
  value       = module.networking.vpc_id
}

output "moodle_url" {
  description = "URL de acesso ao Moodle."
  value       = "http://${module.compute.public_dns}"
}
