# Implementation Plan: docs-arquitetura

> Spec gerada com Claude Code, seguindo o processo de specs e o steering `.kiro/steering/projeto.md`. Ver `docs/processo-desenvolvimento.md`.

## Overview

Entrega do diagrama como código (`docs/diagrams/arquitetura.py` → `docs/img/arquitetura.png`), do documento `docs/architecture-design.md` e da linha da tabela em `docs/processo-desenvolvimento.md`. A ordem começa pelo diagrama, porque o documento o referencia; a seção de custo fica para o fim, porque depende de valores que só o usuário tem (AWS Pricing Calculator).

A entrega está completa quando as verificações da tarefa 9 passam e o custo foi preenchido com os valores do usuário.

---

## Tasks

- [x] 1. Preparar o ambiente do diagrama (WSL)
  - `python3 -m venv ~/.venvs/diagrams` e `~/.venvs/diagrams/bin/pip install diagrams` (fora do repositório e do OneDrive)
  - Conferir `dot -V` e que os ícones usados no design existem na versão instalada (`aws.network.InternetGateway`, `RouteTable`, `PrivateSubnet`; `aws.compute.EC2`; `aws.database.RDS`; `aws.security.IAMRole`; `onprem.client.Users`)
  - Se a instalação falhar: parar e avisar o usuário
  - Resultado: venv em `~/.venvs/diagrams` (WSL), `diagrams` 0.25.1, Graphviz 2.43.0; todos os ícones existem
  - _Requisitos: 1.3, 1.4_

- [x] 2. Criar `docs/diagrams/arquitetura.py` e gerar `docs/img/arquitetura.png`
  - [x] 2.1 Docstring de cabeçalho em PT-BR: o que gera, pré-requisitos (WSL, Graphviz, venv externo), os comandos para regenerar, aviso de não alterar `docs/img/diagrama.png`
  - [x] 2.2 Clusters e nós conforme o design: AWS Cloud → VPC `10.0.0.0/16` → subnet pública `10.0.1.0/24` (1a) → SG EC2 → EC2; DB subnet group com as subnets `10.0.2.0/24` (1a) e `10.0.3.0/24` (1b) e o SG RDS → RDS; IGW e Route Table na VPC; `LabInstanceProfile` ligado à EC2 (tracejado)
  - [x] 2.3 Setas rotuladas: Usuário → IGW (`HTTP :80`), Route Table → EC2 (`HTTP :80`), EC2 → RDS (`PostgreSQL :5432`)
  - [x] 2.4 Caminho de saída calculado a partir de `__file__`; executar o script no WSL com o Python do venv
  - [x] 2.5 Abrir o PNG e conferir item a item o Requisito 2 (legibilidade incluída); ajustar `graph_attr`/rótulos se necessário
  - Ajustes: o RDS usa o ícone `aws.database.RDSPostgresqlInstance` (mesma categoria do `RDS` previsto no design, mais específico); rótulos das subnets privadas quebrados em 3 linhas porque encostavam na borda do cluster na 1ª geração
  - _Requisitos: 1.1, 1.2, 1.5, 2.1–2.7_

- [x] 3. Reescrever `docs/architecture-design.md` — Visão Geral, Diagrama e Decisões de Design
  - Remover o bloco `> **Instruções:**` e todos os `<!-- TODO -->`; título `# Design de Arquitetura — Moodle na AWS`
  - `## Visão Geral`: 3 parágrafos (objetivo, serviços/módulos, como o Moodle sobe e conecta ao RDS, decisões de alto nível)
  - `## Diagrama de Arquitetura`: `![Diagrama de arquitetura](img/arquitetura.png)` + 2–3 linhas do fluxo de uma requisição + referência ao script
  - `## Decisões de Design`: 6 linhas do template (acesso IAM = `LabInstanceProfile`) + 9 decisões do projeto, com as justificativas do design
  - _Requisitos: 3.1–3.4, 4.1–4.3_

- [x] 4. `docs/architecture-design.md` — Componentes
  - As 7 subseções do template, na ordem original, com os valores da tabela "Fontes dos valores" do design
  - Depois delas: `### DB Subnet Group`, `### Key Pair`, `### Data sources (AMI e LabInstanceProfile)`
  - _Requisitos: 5.1–5.3_

- [x] 5. `docs/architecture-design.md` — Segurança e Escalabilidade
  - `## Segurança`: itens agrupados (rede, credenciais, instância, CI) + "Limitação conhecida" (senhas no `user_data`; produção: Secrets Manager ou SSM Parameter Store)
  - `## Escalabilidade`: limites atuais do Learn Lab + tabela de melhorias (ALB + ASG, RDS Multi-AZ, ECR, backend S3 + DynamoDB, OIDC, segredos fora do `user_data`) com a mudança no Terraform/CI de cada uma; aviso de que IAM/ACM são proibidos no Lab
  - _Requisitos: 6.1, 6.2, 7.1, 7.2_

- [x] 6. `docs/architecture-design.md` — Validação
  - `## Validação` ao final: plan com 13 recursos, apply concluído, health check exit 0 no DNS da EC2 em ~8 min, `terraform-plan.yml` verde no GitHub; subseção "Evidências" indicando que os prints serão anexados pelo usuário
  - _Requisitos: 3.5, 9.1, 9.2_

- [x] 7. `docs/architecture-design.md` — Custo Estimado (**depende do usuário**)
  - PARAR e pedir ao usuário os valores e o link do AWS Pricing Calculator, lembrando: EC2 `t3.medium` On-Demand 730 h; RDS `db.t3.micro` Single-AZ, 20 GB **`gp2`**; EBS da EC2 20 GB **`gp3`**; transferência de dados (GB/mês estimados pelo usuário)
  - Preencher a tabela do template só com os valores informados, total e link; sem placeholders
  - Histórico: os valores enviados primeiro pelo usuário (total 232,02 e depois 152,82) vinham de estimativas com outra configuração (EC2 `t3.micro` ou com 1% de uso, RDS `db.m1.medium` com 100 GB, EBS gp2 com snapshots, transferência para outra região). Por pedido do usuário, o Claude Code montou a estimativa no navegador do app, com a configuração do código
  - Resultado: EC2 `t3.medium` On-Demand 100% = 30,37; EBS 20 GB gp3 (3.000 IOPS / 125 MB/s, sem snapshots) = 1,60; 30 GB/mês de saída para a internet = 2,70; RDS `db.t3.micro` Single-AZ, 20 GB gp2, sem Proxy, Database Insights ou suporte estendido = 15,44; **total 50,11 USD/mês** (12 meses: 601,32)
  - Link público (gerado com autorização do usuário e conferido em modo leitura): https://calculator.aws/#/estimate?id=df55659fe12940e8077f2172293e4513465ccc3f
  - _Requisitos: 8.1–8.3_

- [x] 8. Atualizar `docs/processo-desenvolvimento.md`
  - Só a última linha da tabela → `| Documentação de arquitetura e diagrama | Claude Code | \`.kiro/specs/docs-arquitetura/\` |`
  - _Requisitos: 10.1_

- [x] 9. Verificação final
  - `grep -c "<!-- TODO" docs/architecture-design.md` = 0; os 7 títulos `##` presentes (laço `grep -qx` do design); bloco de instruções ausente
  - Revisão do documento contra a tabela "Fontes dos valores" do design
  - `git status --short`: só os 4 arquivos do escopo + os da spec; `docs/img/diagrama.png` sem diff; nenhum arquivo de venv no repositório
  - `pytest tests/`
  - Executada antes e depois do custo: 0 `<!-- TODO`; 7 títulos + `## Validação` presentes; instruções ausentes; `git status` só com os arquivos do escopo; `diagrama.png` sem diff; `pytest tests/` → 99 passed. Repetida após a seção de custo final (tarefa 7): mesmos resultados.
  - _Requisitos: 11.1–11.5_
