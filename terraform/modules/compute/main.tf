# =============================================================================
# Módulo compute — EC2 Amazon Linux 2023 com Docker + Moodle 4.x
#
# Recursos provisionados:
#   - data "aws_ami"                  : AMI mais recente do Amazon Linux 2023
#   - data "aws_iam_instance_profile" : perfil LabInstanceProfile via data source
#   - aws_key_pair                    : par de chaves SSH a partir de var.public_key
#   - aws_instance                    : EC2 t3.medium na subnet pública com
#                                       user_data.sh injetado via templatefile()
#
# Restrição do AWS Learner Lab: o perfil IAM é pré-existente e deve ser
# referenciado via data source. Nenhum recurso aws_iam_role ou
# aws_iam_instance_profile é criado aqui.
# =============================================================================

# -----------------------------------------------------------------------------
# AMI mais recente do Amazon Linux 2023 (x86_64)
# Usar data source evita IDs hardcoded que variam por região e deprecam.
# -----------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# -----------------------------------------------------------------------------
# IAM Instance Profile — referenciado via data source, nunca criado.
# O Learner Lab fornece o perfil (default: LabInstanceProfile) com as
# permissões necessárias para a EC2 interagir com serviços AWS.
# -----------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab" {
  name = var.lab_instance_profile
}

# -----------------------------------------------------------------------------
# Par de chaves SSH
# -----------------------------------------------------------------------------
resource "aws_key_pair" "moodle" {
  key_name   = "${var.project_name}-key"
  public_key = var.public_key

  tags = {
    Name = "${var.project_name}-key"
  }
}

# -----------------------------------------------------------------------------
# Instância EC2
#
# O user_data.sh é renderizado pelo templatefile() com as variáveis de
# conexão ao RDS. O script instala Docker, gera o docker-compose.yml e
# sobe o Moodle automaticamente no primeiro boot.
#
# TODO: Ajuste o tamanho do volume raiz (root_block_device) se o ambiente
#       exigir mais espaço para imagens Docker ou dados do Moodle.
# -----------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                         = data.aws_ami.amazon_linux_2023.id
  instance_type               = var.ec2_instance_type
  subnet_id                   = var.public_subnet_id
  associate_public_ip_address = true
  vpc_security_group_ids      = [var.ec2_security_group_id]
  iam_instance_profile        = data.aws_iam_instance_profile.lab.name
  key_name                    = aws_key_pair.moodle.key_name

  user_data = templatefile("${path.module}/user_data.sh", {
    db_host           = var.db_host
    db_port           = var.db_port
    db_name           = var.db_name
    db_user           = var.db_user
    db_password       = var.db_password
    moodle_admin_pass = var.moodle_admin_pass
  })

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "${var.project_name}-ec2"
  }
}
