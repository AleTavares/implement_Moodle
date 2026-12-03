output "ec2_public_dns" {
  value = aws_instance.moodle.public_dns
}

output "ec2_instance_id" {
  value = aws_instance.moodle.id
}


output "public_ip" {
  description = "IP publico da instancia EC2"
  value       = aws_instance.moodle.public_ip
}

output "public_dns" {
  description = "DNS publico da instancia EC2"
  value       = aws_instance.moodle.public_dns
}
