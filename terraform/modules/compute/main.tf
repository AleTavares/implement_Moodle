# ---------------------------------------------------------------------------
# AMI Amazon Linux 2023 (obtida dinamicamente)
# ---------------------------------------------------------------------------
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ---------------------------------------------------------------------------
# Instance profile existente do Learn Lab (data source — nenhum recurso IAM)
# ---------------------------------------------------------------------------
data "aws_iam_instance_profile" "lab_role" {
  name = var.instance_profile_name
}

# ---------------------------------------------------------------------------
# Key pair para acesso SSH
# ---------------------------------------------------------------------------
resource "aws_key_pair" "this" {
  key_name   = "${var.project_name}-${var.environment}-key"
  public_key = var.ec2_public_key

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-key"
  })
}

# ---------------------------------------------------------------------------
# Instância EC2
# ---------------------------------------------------------------------------
resource "aws_instance" "moodle" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.ec2_instance_type
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.ec2_security_group_id]
  key_name               = aws_key_pair.this.key_name

  iam_instance_profile = data.aws_iam_instance_profile.lab_role.name

  associate_public_ip_address = true

  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_size
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_tokens                 = "required" # IMDSv2 obrigatorio
    http_endpoint               = "enabled"
    http_put_response_hop_limit = 2
    instance_metadata_tags      = "enabled"
  }

  user_data = templatefile("${path.module}/user_data.sh", {
    db_host     = var.db_host
    db_port     = var.db_port
    db_name     = var.db_name
    db_user     = var.db_user
    db_password = var.db_password
    repo_url    = var.repository_url
  })

  user_data_replace_on_change = false

  tags = merge(local.common_tags, {
    Name = "${var.project_name}-${var.environment}-ec2"
  })
}
