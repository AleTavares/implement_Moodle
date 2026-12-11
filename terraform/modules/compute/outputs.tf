# Outputs do módulo compute
# TODO: Expor o IP elástico caso seja adicionado um aws_eip

output "ec2_public_dns" {
  description = "DNS público da EC2"
  value       = aws_instance.moodle.public_dns
}

output "ec2_public_ip" {
  description = "IP público da EC2"
  value       = aws_instance.moodle.public_ip
}

output "ec2_instance_id" {
  description = "ID da instância"
  value       = aws_instance.moodle.id
}
