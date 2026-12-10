# =============================================================================
# Módulo Compute — Recursos
# =============================================================================

# -----------------------------------------------------------------------------
# Data source: LabRole (instance profile pré-existente no AWS Learn Lab)
# O Learn Lab proíbe criar IAM roles/usuários; usar data source é a única opção
# -----------------------------------------------------------------------------

data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}

resource "aws_key_pair" "main" {
  key_name   = var.key_name
  public_key = var.public_key
}

# -----------------------------------------------------------------------------
# AMI Amazon Linux 2023 (última versão estável para AWS)
# -----------------------------------------------------------------------------

data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-6.1-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# -----------------------------------------------------------------------------
# Instância EC2 t3.medium com Docker e Moodle
# -----------------------------------------------------------------------------

resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.vpc_security_group_id]
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name
  key_name               = var.key_name

  user_data = templatefile("${path.module}/user_data.sh", {
    region         = var.region
    db_endpoint    = var.db_endpoint
    db_name        = var.db_name
    db_username    = var.db_username
    db_password    = var.db_password
    admin_password = var.admin_password
  })

  tags = {
    Name        = "${var.environment}-ec2"
    Environment = var.environment
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  user_data_replace_on_change = false
}
