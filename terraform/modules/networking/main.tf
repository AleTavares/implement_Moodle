# =============================================================================
# Módulo networking — VPC, subnets, IGW, route table e security groups
#
# Recursos provisionados:
#   - VPC 10.0.0.0/16 com DNS hostnames habilitado
#   - Subnet pública  10.0.1.0/24 (us-east-1a) — EC2
#   - Subnet privada  10.0.2.0/24 (us-east-1a) — RDS AZ-A
#   - Subnet privada  10.0.3.0/24 (us-east-1b) — RDS AZ-B (exigida pelo subnet group)
#   - Internet Gateway + Route Table pública
#   - Security Group EC2  (ingresso: 80/0.0.0.0/0, 22/ssh_allowed_cidr; egresso: irrestrito)
#   - Security Group RDS  (ingresso: 5432 apenas do SG EC2 — nunca cidr_blocks)
#
# TODO: Para multi-região, parametrize as AZs via variável em vez de hardcoded.
# =============================================================================
#   - Internet Gateway + Route Table pública
#   - Security Group EC2  (ingresso: 80/0.0.0.0/0, 22/ssh_allowed_cidr; egresso: irrestrito)
#   - Security Group RDS  (ingresso: 5432 apenas do SG EC2 — nunca cidr_blocks)
# =============================================================================

# -----------------------------------------------------------------------------
# VPC principal
# -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# -----------------------------------------------------------------------------
# Subnets
# -----------------------------------------------------------------------------

# Subnet pública: hospeda a instância EC2 e recebe IP público automaticamente.
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subnet-public"
  }
}

# Subnet privada AZ-A: primeira subnet do RDS subnet group.
resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1a"

  tags = {
    Name = "${var.project_name}-subnet-private-a"
  }
}

# Subnet privada AZ-B: segunda subnet do RDS subnet group.
# aws_db_subnet_group exige ao menos 2 AZs distintas — esta subnet existe
# exclusivamente para satisfazer esse requisito; nenhuma instância RDS fica aqui.
resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1b"

  tags = {
    Name = "${var.project_name}-subnet-private-b"
  }
}

# -----------------------------------------------------------------------------
# Internet Gateway e roteamento público
# -----------------------------------------------------------------------------

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# Route Table pública: rota padrão via IGW para o tráfego de saída da subnet pública.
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

# Associa a subnet pública à route table pública.
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# -----------------------------------------------------------------------------
# Security Group — EC2
# Permite tráfego HTTP (80) de qualquer origem e SSH (22) apenas do CIDR
# configurado em var.ssh_allowed_cidr. Egresso irrestrito.
# -----------------------------------------------------------------------------
resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-sg-ec2"
  description = "Security Group da instancia EC2: HTTP publico e SSH restrito."
  vpc_id      = aws_vpc.main.id

  # HTTP público — acesso ao Moodle
  ingress {
    description = "HTTP publico para o Moodle"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH restrito ao CIDR informado — nunca deixe 0.0.0.0/0 em produção
  ingress {
    description = "SSH restrito ao CIDR configurado em ssh_allowed_cidr"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  # Egresso irrestrito — a EC2 precisa baixar imagens Docker e pacotes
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
# Permite PostgreSQL (5432) EXCLUSIVAMENTE a partir do Security Group da EC2.
# NUNCA use cidr_blocks nesta regra — isso abriria o banco para CIDRs externos.
# -----------------------------------------------------------------------------
resource "aws_security_group" "rds" {
  name        = "${var.project_name}-sg-rds"
  description = "Security Group do RDS: PostgreSQL acessivel apenas pela EC2."
  vpc_id      = aws_vpc.main.id

  # Ingresso restrito ao SG da EC2 — fonte identificada por security_groups,
  # nunca por cidr_blocks (REQ-3.5, learnlab.md §4).
  ingress {
    description     = "PostgreSQL acessivel apenas pelo Security Group da EC2"
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2.id]
  }

  # Egresso irrestrito — necessário para que o RDS responda às queries da EC2
  egress {
    description = "Egresso irrestrito"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-rds"
  }
}
