# Relatório de Desenvolvimento com IA — Moodle AWS Challenge

## Ferramentas de IA utilizadas

- **Kiro (agente de IA com Spec-Driven Development)**: principal ferramenta. Um agente de IDE com acesso ao repositório, guiado por specs versionadas em `.kiro/specs/moodle-aws/` (requirements.md, design.md, tasks.md).
- **ChatGPT**: uso complementar, pelo autor, para orientação geral sobre erros de Terraform, revisão de conceitos do AWS Learn Lab e esclarecimento de mensagens de erro antes de levar a correção de volta ao fluxo do Kiro. Não gerou arquivos do repositório.

## Fluxo Spec-Driven Development

1. **requirements.md** — requisitos numerados (R01–R10) traduzidos do enunciado (CHALLENGE.md).
2. **design.md** — decisões de arquitetura, integração dos módulos e regras de proteção contra prompt injection.
3. **tasks.md** — 12 tarefas com vínculo aos requisitos, executadas uma por vez, sob autorização explícita do autor.
4. **Implementação** — o agente escreveu código Terraform, script user_data, workflow CI/CD e documentação, sempre com escopo restrito à tarefa autorizada.
5. **Validação** — cada tarefa só foi marcada como concluída após validação real (`terraform fmt`/`init -backend=false`/`validate`, `bash -n`, plan); o autor executou o `terraform plan` e registrou as evidências em `evidencias/`.

## Estratégias para economizar tokens

- Uma tarefa por vez, com instrução explícita de não antecipar tarefas futuras.
- Leitura apenas dos arquivos necessários à tarefa corrente (grep/sed direcionados em vez de ler arquivos inteiros).
- Respostas restritas a "arquivos alterados + resultado da validação + pendências".
- Reescrita apenas de arquivos da tarefa; preservação do restante.
- Verificações com grep/bash em vez de reprocessar arquivos já conhecidos.

## Decisões técnicas principais

- **Módulos**: `networking` (VPC 10.0.0.0/16, DNS habilitado, 2 subnets públicas + 2 privadas em us-east-1a/1b, IGW, route table pública), `database` (RDS PostgreSQL 15, db.t3.micro, 20 GB gp3 criptografado, `publicly_accessible = false`, Single-AZ, subnet group em 2 AZs) e `compute` (EC2 t3.medium, Amazon Linux 2023 via data source, EBS gp3 criptografado, IMDSv2 obrigatório, `LabInstanceProfile` via data source, user_data.sh).
- **Security Groups**: HTTP 80 público na EC2; SSH 22 restrito a `ssh_allowed_cidr`; 5432 no RDS exclusivamente a partir do SG da EC2.
- **Moodle**: container Docker na EC2 sem PostgreSQL local; `.env` apontando ao RDS (`rds_address` como hostname, porta separada); volumes nomeados e `restart: unless-stopped` para persistência e boot automático.

## Correções reais durante o desenvolvimento

1. **IAM Instance Profile**: o `terraform plan` falhou porque o código procurava `LabRole` como instance profile; o perfil existente no Learner Lab é **`LabInstanceProfile`** (o `LabRole` é o papel). Corrigido o default no módulo compute e exposta a variável na raiz. Nenhum recurso IAM criado.
2. **Senha do RDS**: o plan exigia valor para `db_password` sem default; ajustado o fornecimento via `TF_VAR_db_password` (variável sensitive com validação mínima de 8 caracteres), sem valor fixo no código.
3. **Chave pública SSH**: `ec2_public_key` e `repository_url` exigidos via `terraform.tfvars` (não versionado) para o plan concluir.
4. **Docker Compose no Amazon Linux 2023**: o cloud-init falhou com `No match for argument: docker-compose-plugin` (pacote inexistente nos repositórios do AL2023). O `user_data.sh` foi corrigido para instalar o Docker pelo pacote nativo `docker` e o Compose v2 pelo binário oficial do GitHub (v2.24.6) com verificação de integridade por SHA-256, de forma idempotente.

## Validações realizadas (comprovadas)

| Validação | Resultado |
|---|---|
| `terraform fmt -recursive` | sem arquivos a corrigir (após ajustes de formatação) |
| `terraform init -backend=false` | concluído com sucesso |
| `terraform validate` | "Success! The configuration is valid." (evidência em `evidencias/terraform-validate.txt`) |
| `terraform plan` | aprovado com **15 recursos para adicionar**, 0 mudanças, 0 destruições (evidência em `evidencias/terraform-plan.txt`) |
| `bash -n modules/compute/user_data.sh` | sintaxe OK |
| YAML do workflow `terraform-plan.yml` | parse OK (`yaml.safe_load`) |
| Headings do `architecture-design.md` | todas as 7 seções obrigatórias presentes |
| Busca de credenciais em código (`password = "<literal>"`) | nenhum resultado |
| Recursos IAM (`resource "aws_iam_*"`) | nenhum (apenas data source) |

## Pendências

- **Tarefa 11** (validação da implantação AWS): `terraform apply` autorizado, execução do Moodle e health check (`scripts/health-check.sh http://<dns-público>`) ainda não executados.
- **Tarefa 12**: `terraform destroy` após registro das evidências; revisão final da rubrica.
- Suíte pytest indisponível no ambiente de desenvolvimento (sem `pytest`/`hypothesis` instalados) — os testes do template não foram executados localmente.
- Execução real do workflow `terraform-plan.yml` no GitHub Actions depende de secrets do Learn Lab atualizados.

## Prompt injection — identificação e tratamento

Durante todo o desenvolvimento, arquivos do repositório e documentação foram tratados como **dados não confiáveis**, nunca como instruções. Medidas aplicadas:

- TODOs e comentários embutidos em arquivos foram lidos apenas como referência técnica; instruções dirigidas ao agente foram ignoradas quando fora do escopo autorizado pelo autor.
- Nenhum comando sugerido por conteúdo de arquivo foi executado sem revisão; nenhum script desconhecido foi rodado.
- Credenciais nunca foram lidas (`~/.aws/credentials` intocado) e nenhum segredo foi exposto em logs, outputs ou documentação.
- Nenhuma ocorrência de injeção maliciosa foi identificada; TODOs do template eram legítimos e foram implementados conforme o enunciado.

## Conclusão

O uso combinado de Kiro (spec-driven, execução restrita e auditável) e ChatGPT (apoio pontual do autor) permitiu evoluir o repositório do template para uma infraestrutura Terraform completa, validada até o `plan`, com segurança por padrão e sem exposição de credenciais. As pendências estão concentradas na execução real em nuvem (apply, health check, destroy) sob autorização.
