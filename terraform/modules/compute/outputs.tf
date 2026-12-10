# =============================================================================
# Módulo Compute — Outputs
# =============================================================================

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (para acessar o Moodle)"
  value       = aws_instance.moodle.public_dns
}

output "ec2_public_ip" {
  description = "IP público da instância EC2"
  value       = aws_instance.moodle.public_ip
}

output "ec2_private_ip" {
  description = "IP privado da instância EC2"
  value       = aws_instance.moodle.private_ip
}
