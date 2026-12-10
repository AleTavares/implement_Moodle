# Requirements Document

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Introduction

Esta spec entrega `docs/architecture-design.md`, o documento da Categoria 4 da rubrica (20 pts, **critério eliminatório**: sem o arquivo, o desafio é desclassificado). Hoje o arquivo existe, mas é uma cópia do template com todos os blocos `<!-- TODO -->` ainda abertos — na rubrica isso é o nível "Básico" (4–8 pts).

O documento deve descrever a solução **real** do repositório. Todo valor citado (CIDRs, tipos de instância, portas, versões, nomes de variáveis, comandos) é tirado de `terraform/`, `docker/`, `.github/workflows/`, `docs/ci-cd.md` e das specs em `.kiro/specs/` — nada inventado. A spec também cria o diagrama como código (biblioteca Python `diagrams`, com ícones oficiais da AWS) e atualiza a tabela de `docs/processo-desenvolvimento.md`.

Critérios da rubrica que guiam os requisitos:

| Critério | Pontos | Requisito |
|---|---|---|
| Arquivo presente | 4 | 2 |
| Diagrama completo (VPC, subnets, EC2, RDS, SGs, fluxo Internet → IGW → EC2 → RDS) | 6 | 1, 3 |
| Decisões de Design com justificativas reais | 4 | 4 |
| Componentes descrevendo cada recurso | 3 | 5 |
| Custo com valores do AWS Pricing Calculator + link | 3 | 8 |

### Escopo de arquivos

- Reescrito (hoje é cópia do template): `docs/architecture-design.md`.
- Novos: `docs/diagrams/arquitetura.py` (script do diagrama) e `docs/img/arquitetura.png` (imagem gerada).
- Alterado: `docs/processo-desenvolvimento.md` (só a linha "Documentação de arquitetura" da tabela).
- Fora do escopo: todo o código Terraform, Docker e os workflows; `docs/architecture-design-template.md`; `docs/img/diagrama.png` (exemplo do template).

---

## Glossary

- **Documento**: arquivo `docs/architecture-design.md`.
- **Template**: arquivo `docs/architecture-design-template.md`, fornecido pelo professor.
- **Títulos_Obrigatórios**: os 7 títulos de seção do Template, verificados na correção: `## Visão Geral`, `## Diagrama de Arquitetura`, `## Decisões de Design`, `## Componentes`, `## Segurança`, `## Escalabilidade`, `## Custo Estimado`.
- **Script_Diagrama**: arquivo `docs/diagrams/arquitetura.py`.
- **`diagrams`**: biblioteca Python que desenha diagramas de arquitetura a partir de código ("diagrama como código"), com os ícones oficiais dos serviços AWS. Usa o **Graphviz** (programa `dot`) para posicionar as caixas e gerar o PNG.
- **Cluster**: na biblioteca `diagrams`, uma moldura rotulada que agrupa nós (ex.: a VPC contendo as subnets).
- **venv**: ambiente virtual Python, uma pasta isolada com suas próprias bibliotecas, para não poluir o Python do sistema.
- **Venv_Externo**: venv criado fora do repositório (ex.: `~/.venvs/diagrams` no WSL), para não ser versionado nem sincronizado pelo OneDrive.
- **AWS Pricing Calculator**: ferramenta oficial da AWS (https://calculator.aws/) que estima o custo mensal e gera um link compartilhável da estimativa.

---

## Requirements

### Requisito 1 — Diagrama como código

**User Story:** Como aluno, quero gerar o diagrama a partir de um script versionado, para poder regenerá-lo quando a arquitetura mudar e para o diagrama nunca ficar diferente do código.

#### Critérios de Aceitação

1. THE Script_Diagrama SHALL usar a biblioteca `diagrams` com os ícones oficiais da AWS e gerar `docs/img/arquitetura.png`.
2. THE Script_Diagrama SHALL ter um cabeçalho (comentário/docstring em PT-BR) explicando como regenerar a imagem: criação do Venv_Externo, instalação da `diagrams`, dependência do Graphviz e o comando a executar.
3. THE `diagrams` SHALL ser instalada num Venv_Externo, fora do repositório; nenhum arquivo do venv SHALL ser criado dentro do repositório.
4. THE Script_Diagrama SHALL ser executado no WSL (bash), onde o Graphviz já está instalado (`/usr/bin/dot`).
5. THE `docs/img/diagrama.png` SHALL NOT ser alterado.

### Requisito 2 — Conteúdo do diagrama

**User Story:** Como professor, quero ver no diagrama todos os componentes exigidos e o caminho de uma requisição.

#### Critérios de Aceitação

1. THE diagrama SHALL mostrar o fluxo: Usuário/Internet → Internet Gateway → Route Table pública → EC2 → RDS.
2. THE diagrama SHALL mostrar a VPC `10.0.0.0/16` como Cluster, contendo a subnet pública `10.0.1.0/24` (`us-east-1a`) e as subnets privadas `10.0.2.0/24` (`us-east-1a`) e `10.0.3.0/24` (`us-east-1b`), estas agrupadas como o DB subnet group.
3. THE nó da EC2 SHALL identificar `t3.medium`, Amazon Linux 2023 e Docker + Moodle; o nó do RDS SHALL identificar PostgreSQL 15 e `db.t3.micro`.
4. THE Security Groups SHALL aparecer como Clusters rotulados com suas regras: SG da EC2 (80 de `0.0.0.0/0`, 22 do IP autorizado) e SG do RDS (5432 somente a partir do SG da EC2).
5. THE `LabInstanceProfile` SHALL aparecer ligado à EC2.
6. THE setas principais SHALL ter rótulo (`HTTP :80`, `PostgreSQL :5432`).
7. THE imagem SHALL ser legível (texto dos rótulos sem sobreposição) quando aberta.

### Requisito 3 — Estrutura do Documento

**User Story:** Como aluno, quero que o Documento passe na correção automática e não pareça um template meio preenchido.

#### Critérios de Aceitação

1. THE Documento SHALL conter exatamente os 7 Títulos_Obrigatórios, com o mesmo texto do Template.
2. THE Documento SHALL NOT conter nenhum bloco `<!-- TODO` (`grep -c "<!-- TODO" docs/architecture-design.md` = 0) nem o bloco de instruções do Template ("Faça uma cópia deste arquivo…").
3. THE seção "Diagrama de Arquitetura" SHALL exibir `img/arquitetura.png` e 2–3 linhas descrevendo o fluxo de uma requisição.
4. THE Documento SHALL ser escrito em PT-BR e citar apenas valores existentes no repositório.
5. THE Documento SHALL ter, ao final, uma seção `## Validação` (Requisito 9).

### Requisito 4 — Decisões de Design

**User Story:** Como professor, quero ver o porquê de cada escolha, não as frases de exemplo do Template.

#### Critérios de Aceitação

1. THE tabela SHALL manter as 6 linhas do Template (tipo da EC2, engine do banco, classe do RDS, AMI, topologia de rede, acesso IAM), cada uma com justificativa técnica própria, sem copiar os exemplos entre parênteses do Template.
2. THE linha "Acesso IAM na EC2" SHALL refletir o código real (data source `aws_iam_instance_profile` com `name = "LabInstanceProfile"`).
3. THE tabela SHALL acrescentar as decisões do projeto, cada uma com justificativa:
   1. Repositório privado → `Dockerfile` e `docker-compose.prod.yml` embutidos no `user_data` via `templatefile()` (a EC2 não clona o repositório e nenhum token vai no `user_data`).
   2. Instalação automática do Moodle com `install.php` idempotente (só roda se `config.php` não existir).
   3. IMDSv2 obrigatório (`http_tokens = "required"`).
   4. `user_data_base64 = base64gzip(...)` por causa do limite de 16 KB.
   5. Plugins Docker Compose v2 e buildx baixados dos releases oficiais.
   6. Disco raiz de 20 GB `gp3`.
   7. `docker-compose.prod.yml` sem serviço `db` (o banco é o RDS).
   8. `terraform-plan.yml` só manual (credenciais de ~4 h) e tfplan nunca publicado como artifact.
   9. hadolint com `--failure-threshold warning --ignore DL3008`.

### Requisito 5 — Componentes

**User Story:** Como professor, quero conferir cada recurso provisionado com os valores reais do código.

#### Critérios de Aceitação

1. THE seção SHALL manter as subseções do Template (VPC, Subnets, Internet Gateway e Route Table, SG da EC2, SG do RDS, Instância EC2, RDS PostgreSQL), cada uma com nome do recurso Terraform, configuração relevante e papel na solução.
2. THE seção SHALL incluir também o DB subnet group, o `aws_key_pair` e o data source `LabInstanceProfile` (e o data source da AMI).
3. THE valores SHALL ser os do código em `terraform/` (CIDRs, AZs, portas, versões, tamanhos, flags como `publicly_accessible`, `multi_az`, `skip_final_snapshot`).

### Requisito 6 — Segurança

**User Story:** Como professor, quero ver as medidas de segurança e também as limitações assumidas.

#### Critérios de Aceitação

1. THE seção SHALL cobrir: isolamento do RDS (subnet privada, `publicly_accessible = false`); SGs com menor privilégio (5432 por referência ao SG da EC2); `validation` que recusa `0.0.0.0/0` em `ssh_allowed_cidr`; variáveis `sensitive = true` sem `default`; `.gitignore` (tfvars, state, `.env`); `/opt/moodle/.env` com `chmod 600` na EC2; IMDSv2; `permissions: contents: read` no CI; uso do `LabInstanceProfile` sem criar IAM.
2. THE seção SHALL registrar a limitação: as senhas passam pelo `user_data` (visível no console da AWS para quem tem acesso à conta); em produção, AWS Secrets Manager ou SSM Parameter Store.

### Requisito 7 — Escalabilidade

**User Story:** Como professor, quero saber se o aluno entende os limites da solução e como levá-la para produção.

#### Critérios de Aceitação

1. THE seção SHALL descrever as limitações do AWS Learn Lab e da solução atual (uma única EC2 em uma AZ, `db.t3.micro` Single-AZ, state local, credenciais temporárias, sem HTTPS).
2. THE seção SHALL descrever o caminho para produção — ALB + Auto Scaling Group, RDS Multi-AZ, imagem no ECR, backend S3 + DynamoDB, OIDC no CI — e, para cada item, as mudanças no Terraform que ele exigiria.

### Requisito 8 — Custo Estimado

**User Story:** Como aluno, quero uma estimativa com valores reais e verificáveis.

#### Critérios de Aceitação

1. BEFORE escrever esta seção, THE Claude Code SHALL parar e pedir ao usuário os valores e o link do AWS Pricing Calculator.
2. THE seção SHALL usar apenas os valores informados pelo usuário e incluir o link da estimativa; SHALL NOT conter valores inventados nem placeholders.
3. THE linha de EBS SHALL usar o tamanho real do disco raiz (20 GB `gp3`).

### Requisito 9 — Validação

**User Story:** Como aluno, quero registrar no Documento o que já foi comprovado na AWS, para depois anexar os prints.

#### Critérios de Aceitação

1. THE seção `## Validação` SHALL registrar: `terraform plan` com 13 recursos a criar; `terraform apply` concluído; health check com exit 0 no DNS público da EC2, cerca de 8 min após o apply; `terraform-plan.yml` executado com sucesso no GitHub.
2. THE seção SHALL indicar onde os prints serão anexados, sem inventar resultados não informados pelo usuário.

### Requisito 10 — Registro do processo

#### Critérios de Aceitação

1. THE linha "Documentação de arquitetura" da tabela em `docs/processo-desenvolvimento.md` SHALL apontar para `.kiro/specs/docs-arquitetura/`; as outras linhas SHALL NOT mudar.

### Requisito 11 — Verificação

#### Critérios de Aceitação

1. `grep -c "<!-- TODO" docs/architecture-design.md` SHALL retornar 0.
2. THE 7 Títulos_Obrigatórios SHALL estar presentes no Documento (verificado por `grep`).
3. THE `docs/img/arquitetura.png` SHALL ser aberto e conferido visualmente contra o Requisito 2.
4. `pytest tests/` SHALL passar.
5. `git status` SHALL mostrar alterações apenas nos arquivos do escopo (nenhum arquivo de venv, nenhum `.tf`, Docker ou workflow).
