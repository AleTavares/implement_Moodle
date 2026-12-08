# TODO: em produção, trocar a EC2 única por Auto Scaling Group atrás de um
# Application Load Balancer (indisponível de forma confiável no Learn Lab).

# -----------------------------------------------------------------------------
# AMI Amazon Linux 2023 mais recente (x86_64), sem ID fixo
# O padrão "al2023-ami-2023.*" exclui a variante "minimal".
# -----------------------------------------------------------------------------
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# -----------------------------------------------------------------------------
# Instance profile já existente no Learn Lab (criar IAM é proibido no Lab)
# -----------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab" {
  name = "LabInstanceProfile"
}

# -----------------------------------------------------------------------------
# Script de boot: Dockerfile e compose de produção embutidos (repositório
# privado, a EC2 não clona nada). O replace remove "\r" caso a cópia local
# esteja com final de linha CRLF (Windows).
# -----------------------------------------------------------------------------
locals {
  user_data = replace(templatefile("${path.module}/user_data.sh", {
    dockerfile            = file("${path.module}/../../../docker/Dockerfile")
    compose_prod          = file("${path.module}/../../../docker/docker-compose.prod.yml")
    db_host               = var.db_host
    db_port               = var.db_port
    db_name               = var.db_name
    db_username           = var.db_username
    db_password           = var.db_password
    moodle_admin_password = var.moodle_admin_password
  }), "\r", "")
}

resource "aws_key_pair" "moodle" {
  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key
}

resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.ec2_instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_security_group_id]
  key_name               = aws_key_pair.moodle.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab.name

  # Comprimido para ficar bem abaixo do limite de 16 KB do user_data
  user_data_base64 = base64gzip(local.user_data)

  # O user_data só roda no primeiro boot: mudou o script, recria a instância
  user_data_replace_on_change = true

  # IMDSv2 obrigatório (metadados só com token)
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  # 20 GB: a imagem do Moodle + Docker não cabe com folga nos 8 GB da AMI
  root_block_device {
    volume_type = "gp3"
    volume_size = 20
  }

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
