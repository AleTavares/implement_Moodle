# TODO: em produção, expor também o IP elástico (aws_eip) para que o endereço
# não mude quando a instância for parada e iniciada.

output "ec2_public_dns" {
  description = "DNS público da instância EC2 (acesso ao Moodle via http://<dns>)."
  value       = aws_instance.moodle.public_dns
}

output "ec2_instance_id" {
  description = "ID da instância EC2 que executa o Moodle."
  value       = aws_instance.moodle.id
}
