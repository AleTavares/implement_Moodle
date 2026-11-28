# =============================================================================
# Módulo networking — VPC, subnets, IGW, route table, security groups
# =============================================================================

# -----------------------------------------------------------------------------
# VPC principal
# enable_dns_hostnames = true: EC2 recebe DNS público (ec2-X-X-X-X.compute-1.amazonaws.com)
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# -----------------------------------------------------------------------------
# Subnet pública — EC2 fica aqui
# map_public_ip_on_launch = true: EC2 recebe IP público automático
# -----------------------------------------------------------------------------
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.availability_zone_a
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-public"
  }
}

# -----------------------------------------------------------------------------
# Subnets privadas — RDS fica aqui
# O aws_db_subnet_group exige ao menos 2 AZs distintas.
# Subnet B só existe para satisfazer esse requisito da AWS.
# -----------------------------------------------------------------------------
resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr_a
  availability_zone = var.availability_zone_a

  tags = {
    Name = "${var.project_name}-subnet-private-a"
  }
}

resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidr_b
  availability_zone = var.availability_zone_b

  tags = {
    Name = "${var.project_name}-subnet-private-b"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway — único ponto de entrada pública da VPC
# -----------------------------------------------------------------------------
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# -----------------------------------------------------------------------------
# Route table pública — rota padrão 0.0.0.0/0 → IGW
# Associada APENAS à subnet pública. Subnets privadas não têm essa rota.
# -----------------------------------------------------------------------------
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-rt-public"
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Security Group — EC2
# Ingresso: TCP 80 de qualquer origem (Moodle HTTP público)
#           TCP 22 restrito ao CIDR do aluno (SSH de diagnóstico)
# Egresso:  tudo liberado (EC2 precisa acessar internet para downloads e RDS)
# -----------------------------------------------------------------------------
resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-sg-ec2"
  description = "EC2: HTTP publico (80) e SSH restrito (22)"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP publico para o Moodle"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restrito ao CIDR do aluno"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-ec2"
  }
}

# -----------------------------------------------------------------------------
# Security Group — RDS
# Ingresso: TCP 5432 APENAS do SG da EC2 (não de 0.0.0.0/0)
# Usando security_groups em vez de cidr_blocks: vale mesmo se a EC2 trocar de IP.
# Egresso: bloqueado (RDS não precisa iniciar conexões)
# -----------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-sg-rds"
  description = "RDS: PostgreSQL (5432) somente do SG EC2"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL somente da EC2"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  egress {
    description = "Egresso bloqueado para o RDS"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-rds"
  }
}

# TODO: Após o apply, verifique no console AWS: VPC, subnets, IGW e SGs criados corretamente.
