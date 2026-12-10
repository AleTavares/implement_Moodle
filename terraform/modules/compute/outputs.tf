output "ec2_instance_id" {
  description = "ID da instancia EC2."
  value       = aws_instance.moodle.id
}

output "ec2_public_ip" {
  description = "IP publico da instancia EC2."
  value       = aws_instance.moodle.public_ip
}

output "ec2_public_dns" {
  description = "DNS publico da instancia EC2."
  value       = aws_instance.moodle.public_dns
}

# TODO: validar acesso HTTP ao DNS publico no health check (tarefa 11).
