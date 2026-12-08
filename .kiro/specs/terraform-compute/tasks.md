# Implementation Plan: terraform-compute

> Spec gerada com Claude Code, seguindo o processo e o steering do projeto. Ver `docs/processo-desenvolvimento.md`.

## Overview

Implementação do módulo `compute` (EC2 + `user_data.sh`), do `docker-compose.prod.yml` e dos ajustes na raiz do Terraform. A ordem respeita as dependências: primeiro os arquivos que o `templatefile()` lê (`.gitattributes`, compose de produção, script), depois o módulo, depois a raiz. A verificação fecha a spec.

A entrega está completa quando `terraform fmt -check -recursive`, `terraform validate`, a renderização do `user_data` com `bash -n` e `pytest tests/` passam. As tarefas 9.x são do usuário.

---

## Tasks

- [x] 1. Criar `.gitattributes`
  - Regras `*.sh text eol=lf`, `docker/Dockerfile text eol=lf`, `docker/*.yml text eol=lf`
  - Comentário explicando o motivo (bash da EC2 não aceita `\r`)
  - _Requisitos: 2.5_

- [x] 2. Criar `docker/docker-compose.prod.yml`
  - Serviço único `moodle`: `build` (context `.`, `Dockerfile`), `restart: unless-stopped`, `ports: "80:80"`, `env_file: .env`
  - Volumes nomeados `moodle_html:/var/www/html` e `moodle_data:/var/moodledata`
  - Sem `environment` com senha e sem serviço `db`; ao menos um `# TODO:` de melhoria futura (ECR)
  - Não alterar `docker/docker-compose.yml`
  - _Requisitos: 4.1–4.5_

- [x] 3. Criar `terraform/modules/compute/user_data.sh`
  - [x] 3.1 Cabeçalho: `#!/bin/bash`, `set -euo pipefail`, log com `tee -a /var/log/user-data.log`, `# TODO:` de melhoria futura
  - [x] 3.2 Instalação do Docker (`dnf`, `systemctl enable --now docker`) e dos plugins Compose v2.40.3 e buildx v0.39.1 em `/usr/local/lib/docker/cli-plugins/`
  - [x] 3.3 Gravar `/opt/moodle/Dockerfile`, `/opt/moodle/docker-compose.yml` e `/opt/moodle/.env` (`chmod 600`, valores entre aspas simples) via heredoc com delimitador entre aspas
  - [x] 3.4 Obter `public-hostname` via IMDSv2 (token + header) e acrescentar `MOODLE_WWWROOT` ao `.env`
  - [x] 3.5 `docker compose up -d --build`; esperar o RDS na porta com `/dev/tcp` (60 × 10 s), com erro claro no log se esgotar
  - [x] 3.6 Instalação CLI idempotente (`test -f /var/www/html/config.php`), como `www-data`, com senhas lidas de variáveis do contêiner dentro de `sh -c '...'`
  - Todas as variáveis de shell com `$${...}`; nenhum `%{` no script
  - _Requisitos: 2.1, 2.2, 2.4, 3.1–3.4, 5.1–5.7_

- [x] 4. Reescrever `terraform/modules/compute/variables.tf`
  - As 11 entradas da tabela do design; sensíveis (`ec2_public_key`, `db_username`, `db_password`, `moodle_admin_password`) com `sensitive = true` e sem `default`
  - `ec2_public_key` com `description` contendo "chave pública no formato OpenSSH"
  - Remover `aws_region` (não usada); `# TODO:` de melhoria futura
  - _Requisitos: 6.1, 6.5, 6.6_

- [x] 5. Reescrever `terraform/modules/compute/main.tf`
  - `data "aws_ami" "al2023"` (owners `amazon`, `al2023-ami-2023.*-x86_64`, `most_recent`)
  - `data "aws_iam_instance_profile" "lab"` com `LabInstanceProfile`; nenhum `aws_iam_*` como `resource`
  - `locals.user_data` = `replace(templatefile(...), "\r", "")`, lendo `docker/Dockerfile` e `docker/docker-compose.prod.yml` com `file()`
  - `aws_key_pair.moodle` e `aws_instance.moodle` (subnet pública, SG da EC2, `user_data_base64 = base64gzip(...)`, `user_data_replace_on_change = true`, IMDSv2 `required`, disco `gp3` 20 GB, tag `Name`)
  - `# TODO:` de melhoria futura (sem TODO de pendência)
  - _Requisitos: 1.1–1.8, 2.1, 2.3, 2.4_

- [x] 6. Reescrever `terraform/modules/compute/outputs.tf`
  - `ec2_public_dns = aws_instance.moodle.public_dns` e `ec2_instance_id = aws_instance.moodle.id`
  - Remover os TODOs de pendência; `# TODO:` de melhoria futura
  - _Requisitos: 6.2, 6.6_

- [x] 7. Ajustar a raiz do Terraform
  - [x] 7.1 `terraform/main.tf`: bloco `module "compute"` com as entradas vindas de `var.*`, `module.networking` e `module.database`
  - [x] 7.2 `terraform/outputs.tf`: output `ec2_public_dns`; trocar o TODO pendente por TODO de melhoria futura
  - [x] 7.3 `terraform/variables.tf`: `validation` em `moodle_admin_password` (≥ 8, maiúscula, minúscula, número, especial, sem `'`) e em `db_password` (8–41, sem `/`, `@`, `"`, `'`, espaço), mensagens em PT-BR
  - _Requisitos: 6.1, 6.3, 6.4, 6.6; adição aprovada no design (`db_password`)_

- [x] 8. Verificação (Claude Code, sem credenciais)
  > Resultados no WSL: `fmt` exit 0; `validate` "Success!"; `user_data` renderizado com `bash -n` exit 0, 0 caracteres `\r`, 14.158 bytes brutos → 6.280 bytes em `base64gzip` (limite 16.384); senhas com `$`, `!` e `&` chegaram intactas entre aspas simples no `.env`; validações: válidas aceitas, admin fraca / admin com `'` / db com `@` / db curta recusadas; `pytest tests/` 99 passed. URL do Compose v2.40.3 e do buildx v0.39.1 respondem 200. Não verificado: `docker compose config` do compose de produção (Docker indisponível no WSL no momento).
  - [x] 8.1 `terraform fmt -check -recursive` → exit 0
  - [x] 8.2 `terraform init -backend=false` e `terraform validate` → "Success!"
  - [x] 8.3 Renderizar o `user_data` fora do repositório, com senhas fictícias contendo `$`, `!` e `&`: `bash -n` sem erro, nenhum `\r`, tamanho comprimido abaixo de 16 KB
  - [x] 8.4 Teste negativo das validações: senha do admin fraca, senha com `'` e `db_password` com `@` → recusadas; senhas válidas → aceitas
  - [x] 8.5 `pytest tests/` → todos passam
  - [x] 8.6 Atualizar a linha do compute em `docs/processo-desenvolvimento.md` ("a criar" → `.kiro/specs/terraform-compute/`)
  - _Requisitos: 7.1_

- [x] 9. Validação na AWS (usuário, com credenciais)
  - [x] 9.1 `terraform plan` → `Plan: 13 to add` (confirmado pelo usuário)
  - [x] 9.2 `terraform apply`; aguardar ~15 min; `./scripts/health-check.sh http://<ec2_public_dns>` → exit 0 (confirmado pelo usuário: boot concluído em ~8 min, "Moodle disponível" no console da EC2, health check exit 0)
  - [x] 9.3 `terraform destroy` ao final da sessão do Lab (confirmado pelo usuário)
  - _Requisitos: 7.2, 7.3_

---

## Notes

- A ordem 1 → 2 → 3 → 5 é obrigatória: `file()` e `templatefile()` falham no `validate` se os arquivos lidos não existirem.
- Nenhum arquivo temporário da tarefa 8.3/8.4 fica no repositório (pasta temporária fora dele).
- Se a tarefa 9.2 falhar, o diagnóstico começa por `sudo tail -n 100 /var/log/user-data.log` na EC2 (via SSH) ou pelo "Get system log" no console.
