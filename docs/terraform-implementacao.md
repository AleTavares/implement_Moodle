# Implementação Terraform

Documenta o que existe em `terraform/`. Para os comandos genéricos, veja [`terraform-guide.md`](terraform-guide.md) (template).

## Situação real

| Etapa | Situação | Comprovação |
|---|---|---|
| Código implementado | **Sim** (3 módulos + raiz + `user_data.sh`) | Arquivos em `terraform/` |
| `terraform fmt -check -recursive` | **Validado**, exit 0 (26/11/2026) | `evidencias/terraform-fmt.txt`, `terraform-fmt.png` |
| `terraform init -backend=false` | **Validado**, exit 0 (26/11/2026). A 1ª execução, que baixou o provider, não foi capturada | `evidencias/terraform-init.txt`, `terraform-validate.png` |
| `terraform validate` | **Validado**, exit 0 (26/11/2026), após corrigir o erro do nome `sg-` | `evidencias/terraform-validate.txt`, `terraform-validate.png`, `terraform-user-data.txt` |
| Buscas por recursos proibidos no Lab | Sem `aws_iam_*`, Route 53, ACM nem CloudFront. Só o `data "aws_iam_instance_profile"` | `evidencias/terraform-buscas.txt` |
| `terraform plan` | Não executado antes do primeiro `apply`. **Executado** em 07/12/2026 antes da reimplantação (21 a criar) | `evidencias/reimplantacao-aws-2026-12-07.txt` |
| `terraform apply` | **Executado** em dezembro de 2026 (estado local de 04/12/2026 com 21 recursos). Saída completa não capturada | `terraform/terraform.tfstate` (local, ignorado pelo Git), `evidencias/15-moodle-admin-dashboard.png` |
| `terraform destroy` | **Executado em 07/12/2026** para a reimplantação (21 destruídos). A situação da primeira implantação, em outra conta, continua não confirmada | `evidencias/reimplantacao-aws-2026-12-07.txt`, `evidencias/terraform-destroy.png` |
| `user_data.sh` numa EC2 | **Executado** no boot da EC2, segundo a validação por SSH registrada em `docs/architecture-design.md`. Logs não capturados | Sem captura |
| Workflow `terraform-plan.yml` | **Executado com sucesso** no fork em 07/12/2026 (`workflow_dispatch`, execução #2), com init, validate e plan. O `terraform-validate.yml` também passou (#3 e #4) | `evidencias/ci-github-actions-2026-12-07.txt` |

`init` e `validate` não consultam a AWS. Logo, permissões do Lab (leitura do `LabInstanceProfile`, `PassRole`), cotas e a aceitação de `gp3` de 20 GB na EC2 só se confirmam no `plan`/`apply`. O `apply` de dezembro de 2026 concluiu, mas sem saída capturada.

## Estrutura

```
terraform/
├── versions.tf        # Terraform >= 1.5, provider aws ~> 5.0, região us-east-1, backend local
├── main.tf            # liga os módulos
├── variables.tf       # variáveis do módulo raiz
├── outputs.tf         # ec2_public_dns, rds_endpoint, vpc_id
├── .terraform.lock.hcl  # provider aws v5.100.0
└── modules/
    ├── networking/    # VPC, subnets, IGW, route tables, SG sg-app e sg-db
    ├── database/      # DB subnet group + RDS PostgreSQL
    └── compute/       # AMI, instance profile, EC2 e user_data.sh
```

## Dependências entre módulos

`networking` não depende de ninguém. `database` recebe do `networking` os IDs das subnets privadas e do `sg-db`. `compute` recebe a subnet pública 1 e o `sg-app` do `networking`, e o endereço, a porta, o nome e o usuário do banco do `database`. A EC2 só é criada depois do RDS, porque o `user_data` usa o endereço do RDS. A senha do banco é uma variável raiz repassada a `database` e `compute`.

Na criação, a ordem do Terraform é: VPC → subnets, IGW, route tables e SGs → DB subnet group → RDS → EC2.

## Recursos criados (quando houver `apply`)

| Módulo | Recursos |
|---|---|
| networking | `aws_vpc`, `aws_internet_gateway`, 2× `aws_subnet` pública, 2× `aws_subnet` privada, 2× `aws_route_table`, 4× `aws_route_table_association`, 2× `aws_security_group` (`moodle-aws-app`, `moodle-aws-db`), regras `aws_vpc_security_group_ingress_rule`/`egress_rule` |
| database | `aws_db_subnet_group`, `aws_db_instance` |
| compute | `data.aws_ami`, `data.aws_iam_instance_profile`, `aws_instance` |

Valores: VPC `10.0.0.0/16`; públicas `10.0.1.0/24` (us-east-1a) e `10.0.2.0/24` (us-east-1b); privadas `10.0.11.0/24` (1a) e `10.0.12.0/24` (1b); EC2 `t3.micro`; RDS `postgres 15.19`, `db.t3.micro`, `gp3` 20 GB. Detalhes em [`architecture-design.md`](architecture-design.md).

## Variáveis

| Variável | Padrão | Observação |
|---|---|---|
| `ssh_allowed_cidr` | nenhum | Obrigatória. `/32`; `0.0.0.0/0` é rejeitado |
| `db_password` | nenhum | `sensitive`; `TF_VAR_db_password` |
| `moodle_admin_password` | nenhum | `sensitive`; `TF_VAR_moodle_admin_password` |
| `name_prefix` | `moodle-aws` | |
| `key_name` | `vockey` | |
| `root_volume_size` | `20` | GB |
| `db_name` / `db_username` | `moodle` / `moodle` | |
| `moodle_admin_user` / `moodle_admin_email` | `admin` / `admin@example.com` | |
| `repo_url` / `repo_ref` | repositório público do aluno / `main` | Clonado pela EC2 no boot, portanto o código precisa estar **publicado** nesse repositório |

Compute ainda aceita `instance_type`, `instance_profile_name` (`LabInstanceProfile`) e `compose_version` (`v5.7.2`).

## Como executar (pela aluna, no Learner Lab)

```powershell
cd terraform
$env:TF_VAR_ssh_allowed_cidr       = "<seu-IP>/32"
$env:TF_VAR_db_password            = "<senha-forte>"
$env:TF_VAR_moodle_admin_password  = "<senha-forte>"
terraform init
terraform plan
# apply e destroy somente com decisão explícita da aluna e orçamento do Lab
```

Não grave senhas em arquivos. Credenciais do Lab são temporárias e expiram.

## Restrições do Learner Lab respeitadas

Sem `aws_iam_*` (instance profile só por data source), sem Route 53, ACM nem CloudFront, sem NAT Gateway, sem Elastic IP, estado local, `skip_final_snapshot = true` para permitir o `destroy`.

## Limitações conhecidas

- `user_data.sh` e o fluxo de instalação do Moodle na EC2 são **hipóteses não testadas**. A instalação por `install.php` e o tratamento de uma instalação já existente podem precisar de ajuste após o primeiro boot real.
- Senhas ficam no `tfstate` local e no `user_data` (ver Segurança em `architecture-design.md`).
- HTTP sem TLS.
- Cada arquivo `.tf` (exceto `versions.tf`) e o `user_data.sh` têm um comentário `# TODO:` com uma limitação real, porque `tests/test_todo_comments.py` exige isso. A decisão do professor sobre esse teste está pendente.
