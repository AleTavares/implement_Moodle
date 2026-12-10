output "ec2_public_dns" {
  description = "Public DNS name of the EC2 instance running Moodle. Use this to access Moodle at http://<ec2_public_dns>."
  value       = module.compute.ec2_public_dns
}

output "rds_endpoint" {
  description = "Endpoint of the RDS PostgreSQL instance (host:port). Used for diagnostics and reference."
  value       = module.database.db_endpoint
}

output "vpc_id" {
  description = "ID of the VPC created by the networking module. Used for diagnostics and reference."
  value       = module.networking.vpc_id
}

# TODO: adicione recursos ou variáveis opcionais aqui
