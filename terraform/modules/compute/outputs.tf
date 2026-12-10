output "ec2_public_dns" {
  description = "Public DNS name of the Moodle EC2 instance."
  value       = aws_instance.moodle.public_dns
}

output "ec2_instance_id" {
  description = "Instance ID of the Moodle EC2 instance."
  value       = aws_instance.moodle.id
}

# TODO: adicione recursos ou variáveis opcionais aqui
