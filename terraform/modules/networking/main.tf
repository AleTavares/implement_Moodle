# =============================================================================
# Módulo Networking — Recursos
# =============================================================================

# -----------------------------------------------------------------------------
# VPC
# -----------------------------------------------------------------------------

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name        = "${var.environment}-vpc"
    Environment = var.environment
  }
}

# -----------------------------------------------------------------------------
# Subnet Pública (para EC2)
# -----------------------------------------------------------------------------

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.environment}-public"
    Environment = var.environment
    Type        = "public"
  }
}

# -----------------------------------------------------------------------------
# Subnet Privada AZ-A (para RDS)
# -----------------------------------------------------------------------------

resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_cidr_az1
  availability_zone = var.availability_zone

  tags = {
    Name        = "${var.environment}-private-a"
    Environment = var.environment
    Type        = "private"
  }
}

# -----------------------------------------------------------------------------
# Subnet Privada AZ-B (para RDS - subnet group exige 2 AZs)
# -----------------------------------------------------------------------------

resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_cidr_az2
  availability_zone = var.availability_zone_2

  tags = {
    Name        = "${var.environment}-private-b"
    Environment = var.environment
    Type        = "private"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway
# -----------------------------------------------------------------------------

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name        = "${var.environment}-igw"
    Environment = var.environment
  }
}

# -----------------------------------------------------------------------------
# Route Table Pública
# -----------------------------------------------------------------------------

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name        = "${var.environment}-public-rt"
    Environment = var.environment
  }
}

# -----------------------------------------------------------------------------
# Association da Route Table Pública à Subnet Pública
# -----------------------------------------------------------------------------

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Security Group para EC2 (portas 80 e 22)
# -----------------------------------------------------------------------------

resource "aws_security_group" "ec2" {
  name        = "${var.environment}-ec2"
  description = "HTTP publico e SSH restrito"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Moodle HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH (restrito)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_cidr]
  }

  egress {
    description = "Trafego de saida permitido"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.environment}-ec2-sg"
    Environment = var.environment
  }
}

# -----------------------------------------------------------------------------
# Security Group para RDS (porta 5432 apenas do SG EC2)
# -----------------------------------------------------------------------------

resource "aws_security_group" "rds" {
  name        = "${var.environment}-rds"
  description = "PostgreSQL acessivel somente pela EC2"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL do SG EC2"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  egress {
    description = "Trafego de saida permitido"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.environment}-rds-sg"
    Environment = var.environment
  }
}
