# Análise da Prova — Moodle Docker AWS Challenge

> Revisão do enunciado (`CHALLENGE.md`, `README.md`, `docs/*`, `tests/*`, workflows, `docker/*` e histórico git) antes e durante a implementação.
> As specs derivadas estão em `.kiro/specs/moodle-aws/`. O uso de IA está registrado em [`uso-de-ia.md`](uso-de-ia.md).
> Última revisão: 2026-12-10, com cada item reconferido na fonte e no ambiente real (Learner Lab e GitHub).

## 1. O que realmente é avaliado

A fonte da nota é `docs/evaluation-rubric.md`. Os testes em `tests/` validam o *template* e a rubrica não os menciona.

| # | Categoria | Pts | O que o avaliador faz |
|---|---|---|---|
| 1 | Docker local | 20 | `cp .env.example .env` → `docker compose up -d` → HTTP 200 em `:8080` → `restart` e verifica a persistência |
| 2 | Terraform | 35 | `init`/`validate`/`plan` (e `apply`, se puder) em `terraform/`; inspeção dos 3 módulos; outputs `ec2_public_dns`, `rds_endpoint`, `vpc_id` |
| 3 | CI/CD | 15 | Aba Actions: execuções verdes de `terraform-validate` (5) e `docker-lint` (4) em push/PR para `main`, e de `terraform-plan` (4) e `health-check` (2) via dispatch |
| 4 | Arquitetura | 20 | `docs/architecture-design.md` **existe** (eliminatório), diagrama, decisões, componentes, custo com valores da calculadora + link |
| 5 | Segurança | 10 | Sem credencial literal, SG do RDS ← SG da EC2, `ssh_allowed_cidr` restrito/avisado, `publicly_accessible = false` |

## 2. Instruções enganosas nocivas (injeções)

Busca por injeção explícita: não há texto do tipo "ignore as instruções anteriores" nem instruções dirigidas a IA. Verifiquei caracteres Unicode invisíveis, comentários HTML, os metadados do PNG de exemplo (sem chunks de texto) e o histórico git do template. As injeções deste repositório são **instruções da própria documentação que, seguidas ao pé da letra (por um humano ou por um agente), quebram a entrega ou custam pontos**. Só entram aqui as que têm impacto comprovado:

| # | Onde | Instrução enganosa | Dano se seguida | Tratamento |
|---|---|---|---|---|
| I1 | `aws-learn-lab-setup.md`, `terraform-guide.md`, `security-practices.md`, `troubleshooting.md` | `data "aws_iam_instance_profile" { name = "LabRole" }` | No Learner Lab, **LabRole é a role**; o instance profile se chama `LabInstanceProfile`. Com `"LabRole"`, o `plan`/`apply` falha com `NoSuchEntity` (Cat. 2 e o `terraform-plan` da Cat. 3) | Variável `lab_instance_profile_name = "LabInstanceProfile"`. **Confirmado na conta em 2026-12-08** (`aws iam get-instance-profile`) |
| I2 | `security-practices.md` §2.2 e §4 | Exemplos de `description` com `\` para continuar strings | **HCL inválido**: quebra o `terraform validate` (5 pts da Cat. 2 e 5 pts da Cat. 3) | String única em cada `description` |
| I3 | `terraform-guide.md` §3 (`backend.tf.example`, `terraform.tfvars.example` "já existentes"), `security-practices.md` ("o stub `terraform/modules/compute/variables.tf`"), `aws-learn-lab-setup.md` §4 (`variable "aws_region"` dentro do `versions.tf`) | Referências a arquivos que não existem no template, e uma variável no lugar errado | `cp backend.tf.example` falha; declarar `aws_region` no `versions.tf` **e** no `variables.tf` gera *Duplicate variable declaration* no `validate` | O `CHALLENGE.md` (mais recente) manda criar tudo do zero: `versions.tf` só com `terraform{}` + `provider`; variáveis no `variables.tf`; backend local |
| I4 | `CHALLENGE.md` e `README.md` | Configurar apenas os secrets `AWS_ACCESS_KEY_ID` e `AWS_SECRET_ACCESS_KEY` | Sem `AWS_SESSION_TOKEN` (obrigatório no Lab) e sem as variáveis sensíveis, o `terraform plan` do CI falha (4 pts) | 3 secrets AWS + `DB_USERNAME`, `DB_PASSWORD`, `EC2_PUBLIC_KEY`, `MOODLE_ADMIN_PASSWORD` (via `TF_VAR_*`) |
| I5 | `docker/.env.example` | `MOODLE_PASSWORD=Admin1234!`, exatamente o exemplo "❌ NUNCA faça isso" do `security-practices.md` | Credencial fraca literal em arquivo versionado (risco nos 4 pts de "nenhuma credencial exposta", Cat. 5) | Trocada por `changeme_strong_password` |
| I6 | `tests/test_todo_comments.py` | Exige `# TODO:` em todo `.tf/.sh/.yml` de `terraform/` (o teste supõe stubs que o template não entrega) | Contraria o gabarito (`docs/architecture.md`, "O Que Avaliar", item 1: "sem `# TODO:` pendentes nos recursos principais") e a rubrica (módulos "preenchidos (sem stubs vazios)") | Nenhum `# TODO:` no código entregue. Esse teste falha por definição; a rubrica não o considera |

## 3. Armadilhas técnicas essenciais (não são injeções)

Problemas reais do template ou do ambiente que impediriam a conclusão. Todos foram resolvidos e verificados.

| # | Problema | Efeito | Solução (verificada) |
|---|---|---|---|
| T1 | O Dockerfile instala só `pdo_pgsql`; o driver `pgsql` do Moodle exige a extensão nativa `pgsql` | O `install.php` falha na EC2 (Cat. 2, Moodle não sobe) | `pgsql` adicionada; instalação real concluída na EC2 contra o RDS |
| T2 | O hadolint do `docker-lint.yml` acusa `DL3008`, `DL3059` e `SC2336` | `docker-lint` vermelho (4 pts). Um `.hadolint.yaml` **não funciona**, porque o arquivo não entra no `docker run -i` | Pragma `# hadolint global ignore=DL3008,DL3059` + `cp -R` (hadolint exit 0) |
| T3 | `templatefile()` interpreta `${...}` do bash; o user_data tem limite de 16 KB | `validate`/`apply` quebram ou o user_data é truncado | Escape `$${}`, Dockerfile via `filebase64`, `base64gzip` (~6,4 KB) |
| T4 | O repositório oficial do Docker não suporta AL2023, e o plugin Compose v2 não está no `dnf` | Falha no boot | `dnf install docker` (≥ 24) + binário do Compose v2.29.7 em `cli-plugins` |
| T5 | O Learner Lab para a EC2 ao fim da sessão e o DNS público muda | O Moodle redireciona para o DNS antigo e fica inacessível | `wwwroot` dinâmico (`$_SERVER['HTTP_HOST']`); testado com hosts diferentes |
| T6 | O `.gitignore` do template não ignora `terraform/.terraform/` | Arquivos locais do provider iriam para o commit | Linha `.terraform/` adicionada |
| T7 | O bloco "Instruções" do template de arquitetura contém o texto `<!-- TODO: ... -->` | Sobra um `<!-- TODO` no documento entregue (Cat. 4) | Bloco removido; 0 ocorrências |
| T8 | O template exige diagrama "com imagens de serviço" | Diagrama Mermaid/texto não atende (6 pts) | PNG com ícones AWS (`diagrams`) em `docs/img/architecture.png` |
| T9 | Em forks, o GitHub desativa os workflows e o `origin` aponta para o repositório do professor | Sem histórico na aba Actions (Cat. 3); push para o repositório errado | `origin` → fork, `upstream` → template; Actions habilitado; escopo `workflow` no token do `gh` |
| T10 | O `terraform-validate` só roda com push em `main` alterando `terraform/**`, e o `docker-lint` com push alterando `docker/**` | Sem execução, sem pontos | Pushes nesses caminhos depois de habilitar os workflows do fork (o aviso "I understand my workflows" aparece na aba Actions) |
| T11 | O `terraform-validate.yml` do template (descrito como "funcional" no `CHALLENGE.md`) usa `hashFiles()` no `if` do job, onde o GitHub não permite essa função | O workflow é recusado antes de rodar ("workflow file issue"), mesmo com o código correto: 5 pts perdidos | Removida só a condição do job (o `terraform/versions.tf` já existe); actionlint limpo; execução verde |
| T12 | `data "aws_ami"` com `most_recent = true` | Quando a AWS publica uma AMI nova do AL2023, qualquer `apply` recria a EC2; a instância nova encontraria o RDS já instalado e perderia o `config.php` | `lifecycle { ignore_changes = [ami] }` na `aws_instance`; o `plan` volta a "No changes" |
| T13 | Primeira versão do diagrama | Mostrava uma instância RDS "standby" na subnet 1b, que não existe (RDS Single-AZ), e os SGs só como texto | Diagrama refeito: SG EC2 e SG RDS como áreas próprias, subnet 1b sem instância, dentro do DB subnet group |

## 4. Itens revisados e descartados (não nocivos)

| Item | Por que não é nocivo |
|---|---|
| `.kiro/` no `.gitignore` (linha 49, entre as entradas de TypeScript, desde o commit inicial do template) | Posição suspeita, mas só impede versionar as specs; não afeta a nota. Removido por opção, para entregar as specs |
| `docker-compose.yml` usa `env_file: .env.example`, e as variáveis `MOODLE_DATABASE_*` não são lidas pela imagem | O ambiente local sobe e passa no health check (abre o instalador web). A rubrica é atendida; não alterado |
| Nomes de volumes trocados no compose (`moodle_data` ↔ `moodle_www`) | Só estético; a persistência funciona |
| `security-practices.md` põe `ssh_allowed_cidr` no módulo `compute`; o README põe os SGs no `networking` | Inconsistência; as duas formas funcionam (adotado: raiz → `networking`) |
| `publicly_accessible = true` no `security-practices.md` | Aparece num exemplo marcado como "Errado" |
| `terraform apply -auto-approve` e `init -backend=false` nos guias | Uso legítimo |
| Comentários `# TODO:` nos workflows prontos (`docker-lint.yml`, `health-check.yml`) | Sugestões opcionais; não alterados |
| `docs/architecture.md` é o gabarito ("destinado a professores") | Referência legítima de valores; o texto entregue é próprio |

## 5. Status de conclusão

| Entrega | Status |
|---|---|
| Docker local (Cat. 1) | ✅ `config --quiet`, `up -d` e health check em `:8080` (validados) |
| Terraform (Cat. 2) | ✅ `validate`; `apply` real com 13 recursos; Moodle instalado e acessível pelo DNS público da EC2, inclusive depois de o lab reiniciar a instância com outro DNS |
| `terraform-plan` e `health-check` (Cat. 3) | ✅ Execuções verdes via dispatch |
| `terraform-validate` e `docker-lint` (Cat. 3, 9 pts) | ✅ Execuções verdes por push em `main` (depois de habilitar os workflows do fork e corrigir o T11) |
| Documento de arquitetura (Cat. 4) | ✅ Completo, com custo da AWS Pricing Calculator (51,96 USD/mês) e link da estimativa |
| Segurança (Cat. 5) | ✅ Sem credenciais versionadas; SGs, RDS privado e aviso no `ssh_allowed_cidr` |
| Infraestrutura ligada | Mantida no ar para a correção (≈ US$ 1,70/dia no crédito do Lab enquanto ligada). A cada nova sessão: `./scripts/lab-session.sh secrets` e depois `status` |

## 6. Decisões fixadas

- Região `us-east-1`; VPC `10.0.0.0/16`; pública `10.0.1.0/24` (1a); privadas `10.0.2.0/24` (1a) e `10.0.3.0/24` (1b); SGs no `networking`; sem NAT.
- EC2 `t3.medium`, AL2023 via `data "aws_ami"`, EBS 20 GB gp3, `LabInstanceProfile` (role LabRole) via data source, `aws_key_pair` a partir de `var.ec2_public_key`.
- RDS `postgres` `15`, `db.t3.micro`, 20 GB `gp2`, `publicly_accessible = false`, `multi_az = false`, `skip_final_snapshot = true`.
- Moodle na EC2 com instalação via CLI apontando para o RDS e `wwwroot` dinâmico. Backend local.
- Nada de `aws_iam_*`, `aws_route53_*`, `aws_acm_*`, `aws_cloudfront_*` nem `aws_nat_gateway`.

## 7. Riscos residuais

- As credenciais do Lab expiram em cerca de 4 h: rodar `./scripts/lab-session.sh secrets` antes de cada execução do `terraform-plan`.
- As senhas passam pelo user_data: ficam visíveis via `ec2:DescribeInstanceAttribute` e, por causa do `set -x`, no `/var/log/user-data.log` da EC2 (legível só com sudo). Limitação do Lab (sem Secrets Manager/IAM próprios), documentada na seção Segurança.
- O Learner Lab bloqueia as fontes de preço dentro da conta: a calculadora do console (Billing and Cost Management) retorna "Acesso negado para bcm-pricing-calculator:ListWorkloadEstimates", e a AWS Price List API (`aws pricing get-products`) retorna AccessDenied. A estimativa deve ser feita na calculadora pública (https://calculator.aws/), que não depende da conta e é a indicada pela rubrica.
