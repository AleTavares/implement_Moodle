# =============================================================================
# modules/compute/main.tf — Instância EC2 com Docker + Moodle via user_data
# =============================================================================

# TODO: Considere adicionar um Elastic IP à instância EC2 para garantir um
# endereço IP público estático mesmo após reinicializações da instância.

# ---------------------------------------------------------------------------
# Data source — Amazon Linux 2023 AMI (x86_64)
# ---------------------------------------------------------------------------

data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
}

# ---------------------------------------------------------------------------
# Data source — IAM Instance Profile LabRole (pré-existente no AWS Learn Lab)
# NÃO criar resource IAM — usar o perfil provisionado pelo ambiente de lab.
# ---------------------------------------------------------------------------

data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}

# ---------------------------------------------------------------------------
# Key Pair
# ---------------------------------------------------------------------------

resource "aws_key_pair" "main" {
  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key

  tags = {
    Name    = "${var.project_name}-key"
    Project = var.project_name
  }
}

# ---------------------------------------------------------------------------
# Locals — variáveis passadas ao templatefile do user_data
# ---------------------------------------------------------------------------

locals {
  user_data_vars = {
    db_host          = var.db_host
    db_port          = var.db_port
    db_name          = var.db_name
    db_username      = var.db_username
    db_password      = var.db_password
    moodle_username  = var.moodle_username
    moodle_password  = var.moodle_password
    moodle_site_name = var.moodle_site_name
    repository_url   = var.repository_url
    repository_ref   = var.repository_ref
  }
}

# ---------------------------------------------------------------------------
# EC2 Instance
# ---------------------------------------------------------------------------

resource "aws_instance" "main" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.medium"
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.sg_ec2_id]
  key_name               = aws_key_pair.main.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name

  user_data = templatefile("${path.module}/user_data.sh", local.user_data_vars)

  tags = {
    Name    = "${var.project_name}-ec2"
    Project = var.project_name
  }
}
