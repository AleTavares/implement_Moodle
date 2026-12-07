# TODO: Outputs serão preenchidos na spec terraform-compute com os valores reais da instância EC2.

output "ec2_public_dns" {
  # TODO: Será preenchido na spec terraform-compute com aws_instance.main.public_dns.
  value       = null
  description = "DNS público da instância EC2 (preenchido na spec terraform-compute)."
}

output "ec2_instance_id" {
  # TODO: Será preenchido na spec terraform-compute com aws_instance.main.id.
  value       = null
  description = "ID da instância EC2 (preenchido na spec terraform-compute)."
}
