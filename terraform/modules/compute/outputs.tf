output "ec2_public_dns" {
  description = "DNS público da EC2 (ec2-X-X-X-X.compute-1.amazonaws.com)."
  value       = aws_instance.moodle.public_dns
}

output "ec2_public_ip" {
  description = "IP público da EC2."
  value       = aws_instance.moodle.public_ip
}

output "ec2_instance_id" {
  description = "ID da instância EC2."
  value       = aws_instance.moodle.id
}

# TODO: Use ec2_public_dns no health-check.sh e no workflow health-check.yml.
