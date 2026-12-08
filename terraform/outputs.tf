# TODO: em produção, expor a URL HTTPS de um load balancer em vez do DNS da EC2.

output "ec2_public_dns" {
  description = "DNS público da EC2; o Moodle responde em http://<ec2_public_dns>."
  value       = module.compute.ec2_public_dns
  sensitive   = false
}

output "vpc_id" {
  description = "ID da VPC provisionada."
  value       = module.networking.vpc_id
  sensitive   = false
}

output "rds_endpoint" {
  description = "Endpoint do RDS PostgreSQL (hostname sem porta)."
  value       = module.database.rds_endpoint
  sensitive   = false
}
