# Módulo compute: EC2 com Docker que sobe o Moodle via user_data.sh
# TODO: Avaliar Auto Scaling Group + ALB para alta disponibilidade (fora do escopo do Lab)

# Learn Lab não permite criar IAM: reaproveita o instance profile existente
data "aws_iam_instance_profile" "lab" {
  name = var.instance_profile_name
}

data "aws_ami" "al2023" {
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

# Key pair só é criado se uma chave pública for informada
resource "aws_key_pair" "moodle" {
  count = var.ec2_public_key == "" ? 0 : 1

  key_name   = "${var.project_name}-key"
  public_key = var.ec2_public_key
}

resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = var.instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_security_group]
  iam_instance_profile   = data.aws_iam_instance_profile.lab.name
  key_name               = var.ec2_public_key == "" ? null : aws_key_pair.moodle[0].key_name

  user_data = templatefile("${path.module}/user_data.sh", {
    repo_url       = var.repo_url
    db_host        = var.rds_endpoint
    db_port        = var.rds_port
    db_name        = var.db_name
    db_username    = var.db_username
    db_password    = var.db_password
    admin_password = var.moodle_admin_password
  })
  user_data_replace_on_change = true

  metadata_options {
    http_tokens = "required" # IMDSv2
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "${var.project_name}-ec2" }
}
