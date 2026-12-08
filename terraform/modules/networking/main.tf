# TODO: Adicione NAT Gateway nas subnets privadas se a EC2 precisar de acesso externo sem IP público

# Zonas de disponibilidade da regiao atual (evita AZ fixa no codigo)
data "aws_availability_zones" "available" {
  state = "available"
}

# VPC principal
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "moodle-vpc"
  }
}

# Subnet pública — EC2
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "moodle-subnet-public"
  }
}

# Subnet privada AZ-A — RDS primária
resource "aws_subnet" "private_az1" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_az1_cidr
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "moodle-subnet-private-az1"
  }
}

# Subnet privada AZ-B — obrigatória para aws_db_subnet_group (exige 2 AZs)
resource "aws_subnet" "private_az2" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_az2_cidr
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "moodle-subnet-private-az2"
  }
}

# Internet Gateway — acesso da subnet pública à internet
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "moodle-igw"
  }
}

# Route Table pública — rota 0.0.0.0/0 para o IGW
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "moodle-rt-public"
  }
}

# Associação da Route Table pública com a subnet pública
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# Security Group da EC2 — HTTP (80) público, SSH (22) restrito ao CIDR configurável
resource "aws_security_group" "ec2" {
  name        = "moodle-sg-ec2"
  description = "Security Group da instancia EC2 Moodle"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "HTTP publico"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "SSH restrito ao CIDR do administrador"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "moodle-sg-ec2"
  }
}

# Security Group do RDS — porta 5432 apenas do SG da EC2
resource "aws_security_group" "rds" {
  name        = "moodle-sg-rds"
  description = "Security Group do RDS PostgreSQL - acesso apenas da EC2"
  vpc_id      = aws_vpc.main.id

  ingress {
    description     = "PostgreSQL apenas da EC2"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "moodle-sg-rds"
  }
}
