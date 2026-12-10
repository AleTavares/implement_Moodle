# Evidências — Arquitetura
Data: 04/12/2026

## Arquivo docs/architecture-design.md
Presente: ✅
Tamanho: 12.455 bytes
Seções presentes:
  ✅ ## Visão Geral
  ✅ ## Diagrama de Arquitetura (Mermaid com VPC, subnets, EC2, RDS, SGs, IGW, LabRole)
  ✅ ## Decisões de Design (tabela com 9 decisões justificadas)
  ✅ ## Componentes (VPC, Subnets, IGW, SG EC2, SG RDS, EC2, RDS)
  ✅ ## Segurança
  ✅ ## Escalabilidade
  ✅ ## Custo Estimado

TODOs pendentes: NENHUM (<!-- TODO: ausente)

## Diagrama
Cobertura do diagrama Mermaid:
  ✅ VPC com CIDR
  ✅ Subnet pública (EC2)
  ✅ Subnet privada A (RDS)
  ✅ Subnet privada B (DB Subnet Group)
  ✅ Internet Gateway
  ✅ Route Table pública
  ✅ Security Group EC2 (portas e origens)
  ✅ Security Group RDS (porta 5432, origem SG EC2)
  ✅ Instância EC2 (t3.medium, AL2023, Docker, Moodle)
  ✅ RDS PostgreSQL (db.t3.micro, privately_accessible=false)
  ✅ LabRole (via data source)
  ✅ Fluxo Internet → IGW → EC2 → RDS

## Custo Estimado
Tabela presente com valores:
  EC2 t3.medium: ~USD 30,37/mês
  RDS db.t3.micro 20GB gp2: ~USD 25,92/mês
  EBS 20GB gp3: ~USD 1,60/mês
  Transferência ~1GB: ~USD 0,09/mês
  Total: ~USD 57,98/mês

Link da calculadora: genérico (https://calculator.aws/)
PENDÊNCIA: link de estimativa personalizada não gerado
