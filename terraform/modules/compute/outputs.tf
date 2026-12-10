output "public_ip" {
  description = "IP público da EC2."
  value       = aws_instance.this.public_ip
}

output "public_dns" {
  description = "DNS público da EC2."
  value       = aws_instance.this.public_dns
}

output "ec2_public_dns" {
  description = "DNS público da EC2 (alias de public_dns, mantido por compatibilidade)."
  value       = aws_instance.this.public_dns
}

output "ec2_instance_id" {
  description = "ID da instância."
  value       = aws_instance.this.id
}
