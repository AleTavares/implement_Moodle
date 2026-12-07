# Outputs do módulo compute.
# TODO: o acesso usa o DNS público automático da EC2, que muda se a instância for recriada; sem Elastic IP nem Route 53 no Lab (R2.6, R1.2).

output "instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.moodle.id
}

output "public_dns" {
  description = "DNS público da EC2."
  value       = aws_instance.moodle.public_dns
}

output "public_ip" {
  description = "IP público da EC2."
  value       = aws_instance.moodle.public_ip
}
