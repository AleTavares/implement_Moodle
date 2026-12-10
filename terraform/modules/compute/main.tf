# =============================================================================
# Módulo compute — EC2 t3.medium com Amazon Linux 2023
# =============================================================================

# -----------------------------------------------------------------------------
# Data source: AMI mais recente do Amazon Linux 2023 (x86_64) da AWS oficial
# -----------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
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
# Data source: perfil existente que associa a role LabRole à EC2 no Learn Lab
# NÃO criar aws_iam_role — Learn Lab bloqueia criação de IAM roles.
# -----------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab_role" {
  name = "LabInstanceProfile"
}

# -----------------------------------------------------------------------------
# Key pair para acesso SSH à EC2
# A chave privada fica APENAS no ~/.ssh/moodle_key do aluno (nunca no repositório).
# -----------------------------------------------------------------------------
resource "aws_key_pair" "moodle" {
  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key

  tags = {
    Name = "${var.project_name}-key"
  }
}

# -----------------------------------------------------------------------------
# Instância EC2
# IMDSv2 obrigatório (http_tokens = "required"): protege contra SSRF
# Volume raiz gp3: melhor throughput que gp2 sem custo adicional
# user_data: templatefile renderiza o script de bootstrap sem dados secretos
#   — senhas são buscadas do SSM em runtime pelo LabRole
# -----------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.ec2_instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.sg_ec2_id]
  key_name               = aws_key_pair.moodle.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name

  # IMDSv2 obrigatório — impede SSRF que leeria metadados/credenciais
  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.ec2_root_volume_size
    delete_on_termination = true
    encrypted             = true
  }

  # user_data renderizado pelo templatefile — apenas dados não-secretos.
  # Senhas são buscadas do SSM em runtime pelo script de bootstrap.
  user_data = templatefile("${path.module}/user_data.sh", {
    rds_host                       = var.rds_host
    rds_port                       = tostring(var.rds_port)
    db_name                        = var.db_name
    db_username                    = var.db_username
    ssm_db_password_name           = var.ssm_db_password_name
    ssm_moodle_admin_password_name = var.ssm_moodle_admin_password_name
    moodle_admin_user              = var.moodle_admin_user
    moodle_site_name               = var.moodle_site_name
  })

  user_data_replace_on_change = false

  tags = {
    Name = "${var.project_name}-ec2"
  }
}

# TODO: Após o apply, verifique: ssh -i ~/.ssh/moodle_key ec2-user@<ec2_public_dns>
