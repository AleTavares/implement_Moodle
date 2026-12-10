# =============================================================================
# modules/compute/outputs.tf — Outputs do módulo de compute
# =============================================================================

# TODO: Exporte o IP público da instância (aws_instance.main.public_ip) se
# precisar referenciar o endereço IP diretamente, além do DNS público.

output "ec2_public_dns" {
  description = "DNS público da instância EC2 onde o Moodle está hospedado."
  value       = aws_instance.main.public_dns
}

output "ec2_instance_id" {
  description = "ID da instância EC2 criada."
  value       = aws_instance.main.id
}
