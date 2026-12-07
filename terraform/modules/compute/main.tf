# Módulo compute: AMI, instance profile, instância EC2 e user_data (design.md, seção 5.3).
# TODO: usar Auto Scaling e balanceador para alta disponibilidade; no Lab há uma única EC2 sem HA (design.md, seção 11).

# AMI Amazon Linux 2023 com kernel 6.1 (existem variantes 6.12 e 6.18, que ficam de fora).
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# Instance profile existente no Learner Lab: somente leitura, sem criar recursos IAM.
data "aws_iam_instance_profile" "lab" {
  name = var.instance_profile_name
}

resource "aws_instance" "moodle" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [var.security_group_id]
  key_name                    = var.key_name
  iam_instance_profile        = data.aws_iam_instance_profile.lab.name
  associate_public_ip_address = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.root_volume_size
    encrypted   = true
  }

  # As variáveis sensíveis marcam o user_data como sensível no plan.
  # As senhas seguem em base64 para evitar problemas de aspas no shell; continuam sensíveis.
  user_data = templatefile("${path.module}/user_data.sh", {
    repo_url                  = var.repo_url
    repo_ref                  = var.repo_ref
    db_host                   = var.db_host
    db_port                   = var.db_port
    db_name                   = var.db_name
    db_username               = var.db_username
    db_password_b64           = base64encode(var.db_password)
    moodle_admin_user         = var.moodle_admin_user
    moodle_admin_email        = var.moodle_admin_email
    moodle_admin_password_b64 = base64encode(var.moodle_admin_password)
    compose_version           = var.compose_version
  })

  tags = {
    Name = "${var.name_prefix}-ec2"
  }
}
