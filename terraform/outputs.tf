# Outputs do módulo raiz: ec2_public_dns, rds_endpoint e vpc_id (R6).
# TODO: ec2_public_dns é o único acesso, sem Route 53 nem ACM no Lab, e o tráfego é HTTP sem TLS (R1.2, R15).

output "ec2_public_dns" {
  description = "DNS público da EC2, usado para acessar o Moodle por HTTP."
  value       = module.compute.public_dns
}

output "rds_endpoint" {
  description = "Endpoint do RDS no formato host:porta (acessível só a partir da EC2)."
  value       = module.database.endpoint
}

output "vpc_id" {
  description = "ID da VPC."
  value       = module.networking.vpc_id
}
