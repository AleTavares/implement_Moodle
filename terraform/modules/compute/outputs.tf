# =============================================================================
# Módulo compute — outputs
# =============================================================================

output "instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.moodle.id
}

output "public_dns" {
  description = "DNS público da instância EC2 (use para acessar o Moodle e rodar o health-check)."
  value       = aws_instance.moodle.public_dns
}

output "public_ip" {
  description = "IP público da instância EC2."
  value       = aws_instance.moodle.public_ip
}

# Alias mantido para compatibilidade com o output raiz ec2_public_dns
# (terraform/outputs.tf referencia module.compute.ec2_public_dns).
# TODO: Remova este alias após atualizar terraform/outputs.tf para usar module.compute.public_dns.
output "ec2_public_dns" {
  description = "Alias de public_dns — mantido para compatibilidade com o root module."
  value       = aws_instance.moodle.public_dns
}

output "ec2_instance_id" {
  description = "Alias de instance_id — mantido para compatibilidade."
  value       = aws_instance.moodle.id
}
