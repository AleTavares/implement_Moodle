# TODO: Revise as configuracoes deste arquivo antes de executar o deploy.
output "ec2_public_dns" {
  value = aws_instance.moodle.public_dns
}

output "ec2_instance_id" {
  value = aws_instance.moodle.id
}

