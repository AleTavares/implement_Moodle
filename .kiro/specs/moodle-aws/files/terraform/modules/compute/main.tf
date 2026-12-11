# AMI mais recente do Amazon Linux 2023 (x86_64)
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

# Learner Lab não permite criar IAM: usa o instance profile existente (role LabRole)
data "aws_iam_instance_profile" "lab_role" {
  name = var.lab_instance_profile_name
}

resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key

  tags = { Name = "${var.project_name}-key" }
}

# EC2 que instala Docker e sobe o Moodle no boot (user_data.sh)
resource "aws_instance" "this" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_security_group_id]
  key_name               = aws_key_pair.this.key_name
  iam_instance_profile   = data.aws_iam_instance_profile.lab_role.name

  # gzip+base64 para ficar abaixo do limite de 16 KB do user_data
  user_data_base64 = base64gzip(templatefile("${path.module}/user_data.sh", {
    dockerfile_b64 = filebase64("${path.root}/../docker/Dockerfile")
    db_host        = var.db_host
    db_name        = var.db_name
    db_user        = var.db_username
    db_pass        = var.db_password
    admin_pass     = var.moodle_admin_password
  }))
  user_data_replace_on_change = true

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  # A AMI e resolvida so na criacao: uma AMI nova do AL2023 nao recria a instancia existente
  lifecycle {
    ignore_changes = [ami]
  }

  tags = { Name = "${var.project_name}-ec2" }
}
