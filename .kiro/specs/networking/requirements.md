# Requisitos: módulo `networking`

Esta Spec cobre somente o módulo Terraform `terraform/modules/networking/`. O projeto inteiro está em `.kiro/specs/moodle-aws/` (requisitos R2 e R3 são a origem destes). Os requisitos abaixo descrevem o que o código **faz hoje**. Nada foi provisionado: o módulo passou por `terraform fmt -check`, `init -backend=false` e `validate`, mas nunca por `plan` nem `apply`.

## Glossário

- **Módulo**: `terraform/modules/networking/` (`main.tf`, `variables.tf`, `outputs.tf`).
- **Raiz**: `terraform/main.tf`, que instancia o módulo passando só `name_prefix` e `ssh_allowed_cidr`. Os demais valores usam os padrões do módulo.
- **Verificação**: como conferir o requisito sem a AWS (leitura do código ou comando estático).

## Requisitos

### N1. VPC
1. O módulo deve criar uma VPC com o CIDR `var.vpc_cidr` (padrão `10.0.0.0/16`), com `enable_dns_support` e `enable_dns_hostnames` verdadeiros.
   - Implementação: `main.tf`, `aws_vpc.this`. Tag `Name = moodle-aws-vpc`.
   - Verificação: ler `aws_vpc.this`; `terraform validate`.

### N2. Subnets
1. O módulo deve criar uma subnet pública por item de `var.public_subnet_cidrs` (padrão `10.0.1.0/24` e `10.0.2.0/24`), cada uma na zona de mesmo índice de `var.availability_zones` (padrão `us-east-1a` e `us-east-1b`), com `map_public_ip_on_launch = true`.
   - Implementação: `main.tf`, `aws_subnet.public`. Tags `moodle-aws-public-1` e `moodle-aws-public-2`.
2. O módulo deve criar uma subnet privada por item de `var.private_subnet_cidrs` (padrão `10.0.11.0/24` em `us-east-1a` e `10.0.12.0/24` em `us-east-1b`), sem IP público automático.
   - Implementação: `main.tf`, `aws_subnet.private`. Tags `moodle-aws-private-1` e `moodle-aws-private-2`.
3. `var.availability_zones` deve ter pelo menos duas zonas distintas; caso contrário a validação rejeita o valor.
   - Implementação: `variables.tf`, bloco `validation` de `availability_zones`.
4. Limitação conhecida: o código não valida que as listas de CIDRs tenham o mesmo tamanho de `availability_zones`. Listas maiores que o número de zonas causam erro de índice no `plan`.

### N3. Internet Gateway e rotas
1. O módulo deve criar um Internet Gateway anexado à VPC.
   - Implementação: `main.tf`, `aws_internet_gateway.this` (`moodle-aws-igw`).
2. O módulo deve criar uma route table pública com a rota `0.0.0.0/0` para o Internet Gateway, associada a **todas** as subnets públicas.
   - Implementação: `aws_route_table.public` (`moodle-aws-rt-public`) e `aws_route_table_association.public` (`count = length(aws_subnet.public)`).
3. O módulo deve criar uma route table privada **sem** rota para a internet (somente a rota local da VPC), associada a **todas** as subnets privadas.
   - Implementação: `aws_route_table.private` (`moodle-aws-rt-private`, sem bloco `route`) e `aws_route_table_association.private`.
4. Com os padrões, há 4 associações de route table (2 públicas e 2 privadas).
5. O módulo não deve criar NAT Gateway nem Elastic IP.
   - Verificação: nenhum recurso `aws_nat_gateway` ou `aws_eip` em `terraform/` (busca por texto). O arquivo `docs/evidencias/terraform-buscas.txt` **não** inclui essa busca.

### N4. Security Group da EC2 (`sg-app`)
1. O módulo deve criar o Security Group com nome de recurso `moodle-aws-app` e tag `Name = sg-app`. (A AWS rejeita nomes de recurso começando com `sg-`; a tag guarda o nome pedido pela prova.)
   - Implementação: `aws_security_group.app`.
2. O Security Group deve permitir entrada TCP 80 de `0.0.0.0/0`.
   - Implementação: `aws_vpc_security_group_ingress_rule.app_http`.
3. O Security Group deve permitir entrada TCP 22 somente de `var.ssh_allowed_cidr`.
   - Implementação: `aws_vpc_security_group_ingress_rule.app_ssh`.
4. `var.ssh_allowed_cidr` não tem valor padrão, não pode ser `0.0.0.0/0` e deve ser um CIDR válido terminado em `/32`.
   - Implementação: `variables.tf`, duas `validation` em `ssh_allowed_cidr`.
   - Verificação: ausência de `default` na variável (conferido em `docs/evidencias/terraform-buscas.txt`).
5. O Security Group deve permitir todo o tráfego de saída.
   - Implementação: `aws_vpc_security_group_egress_rule.app_all` (`ip_protocol = "-1"`, `0.0.0.0/0`).

### N5. Security Group do RDS (`sg-db`)
1. O módulo deve criar o Security Group com nome de recurso `moodle-aws-db` e tag `Name = sg-db`.
   - Implementação: `aws_security_group.db`.
2. O Security Group deve permitir entrada TCP 5432 **somente** com origem no Security Group da EC2 (`referenced_security_group_id`), sem nenhum CIDR.
   - Implementação: `aws_vpc_security_group_ingress_rule.db_postgres`.
3. O Security Group do RDS não deve ter regra com origem `0.0.0.0/0`.
   - Verificação: as ocorrências de `0.0.0.0/0` em `terraform/` ficam só na rota pública, no SG da EC2 e na validação de `ssh_allowed_cidr` (`docs/evidencias/terraform-buscas.txt`).
4. O módulo não declara regra de saída para o RDS. Segundo o comportamento documentado do provider AWS, o Terraform remove a regra de saída padrão ao criar o Security Group, então o RDS fica sem saída liberada. Isso não foi confirmado na AWS (depende do `plan`/`apply`).

### N6. Saídas
1. O módulo deve exportar `vpc_id`, `public_subnet_ids`, `private_subnet_ids` (na ordem das zonas), `ec2_security_group_id` e `rds_security_group_id`.
   - Implementação: `outputs.tf`.
2. A raiz deve usar `public_subnet_ids[0]` para a EC2, `private_subnet_ids` para o RDS e os IDs dos Security Groups para `compute` e `database`.
   - Implementação: `terraform/main.tf`.

### N7. Restrições do Learner Lab
1. O módulo não deve declarar recursos `aws_iam_*`, `aws_route53_*`, `aws_acm_*` nem `aws_cloudfront_*`.
   - Verificação: `docs/evidencias/terraform-buscas.txt` (0 ocorrências nos 4 padrões).

### N8. Qualidade estática
1. O módulo deve passar em `terraform fmt -check -recursive`, `terraform init -backend=false` e `terraform validate`, sem CR nos arquivos.
   - Verificação: `docs/evidencias/terraform-fmt.txt`, `terraform-init.txt`, `terraform-validate.txt`, `terraform-validate.png`, `terraform-buscas.txt`.

## Fora do escopo e não comprovado

- Que a conta do Learner Lab permita criar VPC, subnets, IGW, route tables e Security Groups (só se confirma no `plan`/`apply`).
- Que as zonas `us-east-1a` e `us-east-1b` aceitem os tipos de instância usados pelos outros módulos.
- Qualquer comportamento em execução: o módulo não foi planejado nem aplicado até a redação desta Spec. O `terraform apply` posterior está em `docs/architecture-design.md`.
