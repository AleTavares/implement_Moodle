# Design: módulo `networking`

Descreve o módulo `terraform/modules/networking/` **como está implementado**. Os requisitos estão em `requirements.md` (N1 a N8). Nada foi provisionado até a redação desta Spec; o `terraform apply` posterior e a situação atual dos recursos estão em `docs/architecture-design.md` e `docs/SECURITY-INCIDENT.md`.

## 1. Visão geral

O módulo cria a rede onde rodam a EC2 do Moodle e o RDS: uma VPC, duas subnets públicas, duas subnets privadas, um Internet Gateway, duas route tables e dois Security Groups. A EC2 usa a primeira subnet pública. O RDS usa as duas subnets privadas por meio do DB subnet group do módulo `database`.

```
Internet -> IGW -> rt-public -> subnet pública 1 (EC2, sg-app)
                                   |  TCP 5432 (sg-db aceita só de sg-app)
                                   v
              rt-private (só rota local) -> subnets privadas 1 e 2 (RDS, sg-db)
```

## 2. Recursos

| Recurso Terraform | Nome/tag | Configuração real |
|---|---|---|
| `aws_vpc.this` | `moodle-aws-vpc` | `10.0.0.0/16`, DNS support e hostnames ligados |
| `aws_internet_gateway.this` | `moodle-aws-igw` | Anexado à VPC |
| `aws_subnet.public[0]` | `moodle-aws-public-1` | `10.0.1.0/24`, `us-east-1a`, IP público automático |
| `aws_subnet.public[1]` | `moodle-aws-public-2` | `10.0.2.0/24`, `us-east-1b`, IP público automático |
| `aws_subnet.private[0]` | `moodle-aws-private-1` | `10.0.11.0/24`, `us-east-1a` |
| `aws_subnet.private[1]` | `moodle-aws-private-2` | `10.0.12.0/24`, `us-east-1b` |
| `aws_route_table.public` | `moodle-aws-rt-public` | Rota `0.0.0.0/0` para o IGW |
| `aws_route_table.private` | `moodle-aws-rt-private` | Sem rotas além da local |
| `aws_route_table_association.public[0..1]` | | Liga `rt-public` às duas subnets públicas |
| `aws_route_table_association.private[0..1]` | | Liga `rt-private` às duas subnets privadas |
| `aws_security_group.app` | recurso `moodle-aws-app`, tag `Name = sg-app` | Ver seção 3 |
| `aws_security_group.db` | recurso `moodle-aws-db`, tag `Name = sg-db` | Ver seção 3 |

Subnets e associações usam `count` sobre as listas de variáveis. Sem NAT Gateway e sem Elastic IP. A VPC padrão do Lab não é usada.

## 3. Security Groups e regras

| Regra (recurso) | SG | Sentido | Protocolo e porta | Origem/destino |
|---|---|---|---|---|
| `app_http` | `sg-app` | Entrada | TCP 80 | `0.0.0.0/0` |
| `app_ssh` | `sg-app` | Entrada | TCP 22 | `var.ssh_allowed_cidr` (`/32`) |
| `app_all` | `sg-app` | Saída | Todos | `0.0.0.0/0` |
| `db_postgres` | `sg-db` | Entrada | TCP 5432 | Security Group `sg-app` (`referenced_security_group_id`) |

O `sg-db` não tem regra de saída declarada. As regras usam os recursos `aws_vpc_security_group_*_rule`, não blocos inline. O nome do recurso evita o prefixo `sg-`, rejeitado pela AWS; o nome `sg-app`/`sg-db` fica na tag `Name`. Essa correção veio de uma falha real do `terraform validate` (registrada em `docs/evidencias/terraform-validate.txt`).

## 4. Interface

Entradas (`variables.tf`):

| Variável | Padrão | Validação |
|---|---|---|
| `name_prefix` | `moodle-aws` | nenhuma |
| `vpc_cidr` | `10.0.0.0/16` | nenhuma |
| `availability_zones` | `["us-east-1a", "us-east-1b"]` | pelo menos 2 e distintas |
| `public_subnet_cidrs` | `["10.0.1.0/24", "10.0.2.0/24"]` | nenhuma |
| `private_subnet_cidrs` | `["10.0.11.0/24", "10.0.12.0/24"]` | nenhuma |
| `ssh_allowed_cidr` | **sem padrão** | diferente de `0.0.0.0/0`; CIDR válido terminado em `/32` |

Saídas (`outputs.tf`): `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `ec2_security_group_id`, `rds_security_group_id`.

Uso na raiz (`terraform/main.tf`): passa `name_prefix` e `ssh_allowed_cidr`. A raiz envia `public_subnet_ids[0]` e o `ec2_security_group_id` ao módulo `compute`, e `private_subnet_ids` e o `rds_security_group_id` ao módulo `database`.

## 5. Decisões

| Decisão | Motivo |
|---|---|
| 2 subnets públicas e 2 privadas em 2 AZs | A prova pede duas de cada tipo. O DB subnet group do RDS exige 2 AZs. A segunda pública reserva a AZ b para evolução |
| Sem NAT Gateway | O RDS não precisa de internet, e o NAT teria custo contínuo no Lab |
| Sem Elastic IP | Evita custo e dependência. A EC2 recebe IP público automático da subnet |
| SG do RDS por referência ao SG da EC2 | Aplica menor privilégio sem depender de CIDR |
| `ssh_allowed_cidr` obrigatório e `/32` | Evita SSH aberto à internet |
| Regras como recursos `aws_vpc_security_group_*_rule` | Padrão atual do provider; evita conflito entre regras inline e recursos separados |

## 6. Limitações e riscos

- Porta 80 aberta para `0.0.0.0/0` (exigência da prova) e tráfego HTTP sem TLS.
- Sem validação de tamanho das listas de CIDR contra `availability_zones` (N2.4).
- Cada arquivo do módulo traz um comentário `# TODO:` com uma limitação real, porque `tests/test_todo_comments.py` exige isso. A decisão do professor sobre o teste está pendente (tarefa 2 da Spec `moodle-aws`).
- Nenhum `plan`, `apply` ou `destroy` foi executado.
