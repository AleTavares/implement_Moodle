---
inclusion: always
---

# Regras do Projeto — Moodle Docker AWS Challenge

Estas regras aplicam-se a toda geração de código, infraestrutura e documentação deste projeto.
Violações das seções marcadas como **[ELIMINATÓRIO]** ou **[BLOQUEIO]** invalidam a entrega.

---

## 1. Restrições absolutas do AWS Learner Lab [BLOQUEIO]

O AWS Learn Lab usa o papel `LabRole` com permissões restritas.
Os recursos abaixo **nunca** devem aparecer como bloco `resource` no Terraform:

| Tipo de recurso proibido | Motivo |
|---|---|
| `aws_iam_role` | Criação de roles IAM bloqueada pelo Learn Lab |
| `aws_iam_role_policy` | Idem |
| `aws_iam_instance_profile` | Use o data source do `LabRole` existente |
| `aws_iam_user` | Criação de usuários IAM bloqueada |
| `aws_route53_zone` / `aws_route53_record` / `aws_route53_*` | Route 53 não disponível no Learn Lab |
| `aws_acm_certificate` / `aws_acm_*` | ACM não disponível no Learn Lab |
| `aws_cloudfront_distribution` / `aws_cloudfront_*` | CloudFront não disponível no Learn Lab |

Qualquer um desses blocos causa `AccessDenied` no `terraform apply` e inviabiliza a entrega.

### Como referenciar o LabRole corretamente

Sempre via **data source** — nunca criar:

```hcl
data "aws_iam_instance_profile" "lab_role" {
  name = "LabRole"
}

resource "aws_instance" "moodle" {
  # ...
  iam_instance_profile = data.aws_iam_instance_profile.lab_role.name
}
```

---

## 2. Versões obrigatórias do provider e do Terraform

O `terraform/versions.tf` deve declarar exatamente:

```hcl
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

- Terraform **>= 1.5** — versão mínima exigida pela rubrica.
- Provider AWS **~> 5.0** — versões 4.x têm atributos diferentes e quebram os módulos.

Não reduza nem remova essas restrições de versão.

---

## 3. Variáveis sensíveis

Toda variável que carregue dado secreto deve ser declarada com `sensitive = true`:

```hcl
variable "db_password" {
  type        = string
  description = "Senha do banco de dados RDS PostgreSQL."
  sensitive   = true
}

variable "db_username" {
  type        = string
  description = "Usuário do banco de dados RDS PostgreSQL."
  sensitive   = true
}
```

Regra: se o valor não pode aparecer em log ou saída de `terraform plan`, declare como `sensitive = true`.
Senhas, tokens, chaves privadas e segredos de aplicação sempre se enquadram nessa categoria.

---

## 4. Regra de segurança do Security Group do RDS

O Security Group do RDS **só** pode aceitar tráfego na porta 5432 originado do Security Group da EC2.
Nunca use `0.0.0.0/0` ou `::/0` como origem para a porta 5432.

Exemplo correto no módulo `networking`:

```hcl
resource "aws_security_group_rule" "rds_from_ec2" {
  type                     = "ingress"
  from_port                = 5432
  to_port                  = 5432
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.ec2.id
  security_group_id        = aws_security_group.rds.id
  description              = "PostgreSQL acessível apenas pela EC2"
}
```

Ou de forma equivalente dentro do bloco `aws_security_group` usando `ingress` com `security_groups`.
O uso de `cidr_blocks` em qualquer regra de ingresso na porta 5432 é proibido.

---

## 5. Critério eliminatório — `docs/architecture-design.md` [ELIMINATÓRIO]

- O arquivo `docs/architecture-design.md` **precisa existir** no repositório entregue.
- Sua ausência causa **desclassificação automática**, independentemente da pontuação nas demais categorias.
- O arquivo deve ser gerado a partir de `docs/architecture-design-template.md`, com **todos** os blocos `<!-- TODO: -->` substituídos por conteúdo real.
- **Nenhum `<!-- TODO: -->` pode permanecer** no arquivo final — a rubrica zera a Categoria 4 se houver blocos não preenchidos.
- Todas as seções de `docs/architecture-design-template.md` devem ser mantidas com os mesmos títulos, na ordem original: **Visão Geral**, **Diagrama de Arquitetura**, **Decisões de Design**, **Componentes** (e suas subseções: VPC, Subnets, Internet Gateway e Route Table, Security Group — EC2, Security Group — RDS, Instância EC2, RDS PostgreSQL), **Segurança**, **Escalabilidade** e **Custo Estimado**. Não remova nem renomeie nenhum desses títulos.

---

## 6. Outras regras de segurança e boas práticas

- **RDS não público:** `publicly_accessible = false` é obrigatório no `aws_db_instance`.
- **Sem credenciais no código:** nenhuma senha, token ou access key em texto literal em arquivos rastreados pelo Git. Use `terraform.tfvars` (já no `.gitignore`) e variáveis de ambiente.
- **SSH restrito:** `ssh_allowed_cidr` deve ser um CIDR específico (IP próprio), não `0.0.0.0/0`. Se usar `0.0.0.0/0` para facilitar testes, adicione comentário de aviso explícito no código.
- **`terraform fmt` antes de commitar:** o workflow `terraform-validate.yml` falha em arquivos não formatados.
- **Subnet group do RDS com 2 AZs:** `aws_db_subnet_group` exige ao menos duas subnets em AZs distintas (ex.: `us-east-1a` e `us-east-1b`).
- **Region padrão:** `us-east-1`. Não altere sem instrução explícita do professor.

---

## 7. Resumo de verificação antes de cada commit

| Checklist | Regra de referência |
|---|---|
| Nenhum `resource "aws_iam_role"`, `aws_iam_user`, `aws_route53_*`, `aws_acm_*`, `aws_cloudfront_*` | Seção 1 |
| `LabRole` referenciado apenas via `data "aws_iam_instance_profile"` | Seção 1 |
| `versions.tf` com `required_version >= 1.5` e provider `~> 5.0` | Seção 2 |
| Variáveis sensíveis com `sensitive = true` | Seção 3 |
| SG do RDS: porta 5432 aceita somente do SG da EC2 | Seção 4 |
| `docs/architecture-design.md` existe e sem nenhum `<!-- TODO: -->` | Seção 5 |
| `publicly_accessible = false` no RDS | Seção 6 |
| Nenhuma credencial em texto literal rastreada pelo Git | Seção 6 |
