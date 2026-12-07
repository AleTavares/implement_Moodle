# Índice de evidências

Cada linha liga uma atividade a um arquivo desta pasta. O conteúdo dos registros originais não foi alterado. Em 06/12/2026, só a codificação de `docker-local.txt` e dos `06-*.txt` foi corrigida (caracteres como "…", "—", "✓" e "á" estavam gravados com a página de código errada) e o BOM foi removido dos `.txt`. "Tarefa" refere-se à numeração de `.kiro/specs/moodle-aws/tasks.md`. Esse índice descreve apenas o que existe; um arquivo listado como "ressalva" não prova mais do que está escrito.

## Docker local

| Atividade | Comando | Resultado | Arquivo | Tarefa |
|---|---|---|---|---|
| Validar o compose | `docker compose ... config` (texto do comando não gravado no arquivo) | Exit code 0 | `docker-local.txt` | 3 |
| Build da imagem | `docker compose -f docker/docker-compose.yml build` (25/11/2026 11:39) | Imagem `docker-moodle` construída. Usou cache. Linhas `NativeCommandError` são ruído do PowerShell | `docker-build-image.png` | 4 |
| Subir o ambiente | `docker compose -f docker/docker-compose.yml up -d` (25/11/2026 11:43) | `db` e `moodle` em execução; contêiner `moodle` recriado | `docker-compose-up.png` | 4 |
| Estado dos contêineres | `docker compose -f docker/docker-compose.yml ps` | `docker-db-1` saudável; `docker-moodle-1` ativo, porta 8080→80. Saída registrada em `docker-local.txt`. A captura `print-docker-ps.png`, citada em versões anteriores deste índice, não existe nesta pasta | `docker-local.txt` | 4 |
| Health check | `scripts/health-check.sh http://localhost:8080` (24/11/2026) | Aprovado. **Anterior à recriação do contêiner de 25/11** | `health-check.png` | 5 |

## Testes do repositório

| Atividade | Comando | Resultado | Arquivo | Tarefa |
|---|---|---|---|---|
| Testes automatizados | `pytest` (comando exato visível só no topo da captura completa) | 64 passed em 8,63 s | `pytest-resumo.png` | (suporte) |

## Workflow do Kiro

| Atividade | Resultado | Arquivo | Tarefa |
|---|---|---|---|
| Reimplantação de 07/12/2026: `plan` (21 a criar), `apply`, Moodle com HTTP 200, health check local e no GitHub, `destroy` (21 destruídos) e conferência na AWS | Chave nova `moodle-new`; estado da conta antiga guardado à parte | `reimplantacao-aws-2026-12-07.txt`, `terraform-apply.png`, `terraform-plan-sem-mudancas.png`, `terraform-destroy.png` | (AWS) |
| Execuções do GitHub Actions: `terraform-validate` #3 e #4 e `terraform-plan` #2, todas com sucesso | Passos e links das execuções, obtidos pela API pública do GitHub. Inclui também `docker-lint` (#6 e #7) e `health-check` (#2) | `ci-github-actions-2026-12-07.txt`, `terraform-validate-git.png`, `terraform-plan-git.png`, `Docker-Lint-git.png` | (CI) |
| Histórico resumido das sessões com o Kiro (pedidos, ações e resultados), sem dados sensíveis | Resumo, não transcrição literal | `historico-conversa-kiro.md` | (todas) |
| Execução do workflow `moodle-validation` | Captura da execução e relatório técnico. O relatório (`kiro-workflow.md`) cita caminhos locais com o nome de usuário do Windows; revisar antes de publicar | `kiro-workflow.png`, `kiro-workflow.md` | 22 |

## Terraform (somente verificação estática)

| Atividade | Comando | Resultado | Arquivo | Tarefa |
|---|---|---|---|---|
| Formatação | `terraform fmt -check -recursive -no-color` (26/11/2026 16:20) | Exit 0 | `terraform-fmt.txt`, `terraform-fmt.png` | 16 |
| Inicialização sem backend | `terraform init -backend=false -input=false -no-color` | Exit 0, provider `aws v5.100.0` | `terraform-init.txt`, `terraform-validate.png` | 16 |
| Validação | `terraform validate -no-color` | `Success! The configuration is valid.`, exit 0. Nota no arquivo: a 1ª execução falhou por nome de SG com `sg-` e foi corrigida | `terraform-validate.txt`, `terraform-validate.png` | 16 |
| Buscas por recursos proibidos | busca por `aws_iam_*`, Route 53, ACM, CloudFront etc. | Nenhum recurso proibido; só o data source do instance profile | `terraform-buscas.txt` | 16 |
| `user_data.sh` e módulo compute | `fmt`, `init`, `validate` após a tarefa 14 (26/11/2026 17:44) | Exit 0; nota: 1ª execução falhou por sintaxe de variável em comentário e foi corrigida | `terraform-user-data.txt` | 14 |

## Consultas somente leitura à AWS (capturas)

Feitas para sustentar as escolhas do design. Nenhum recurso foi criado.

| Consulta | Arquivo | Tarefa |
|---|---|---|
| Detalhes e lista de AMIs Amazon Linux 2023 | `ec2-ami-details.png`, `ec2-available-amis.png` | 9 |
| Zonas de disponibilidade | `ec2-availability-zones.png` | 9 |
| VPC padrão: subnets e route table | `ec2-default-vpc-subnets.png`, `ec2-default-vpc-route-table.png` | 9 |
| Tipo de instância e especificações (`t3.micro`, tipo final da EC2) | `ec2-instance-type.png`, `ec2-instance-specifications.png` | 9 |
| Suporte a EBS | `ec2-ebs-support.png` | 9 |
| Identidade (região `us-east-1`, role `voclabs`), captura mascarada aprovada para publicação | `07-aws-identify-mascarada.png`, `aws-identity-mascarada-v2.png`, `07-aws-identity-validacao.txt` | 7 |
| `LabInstanceProfile` com a role `LabRole`, captura aprovada para publicação | `08-instance-profile.png`, `08-instance-profile-vockey.txt` | 8 |
| Key pair `vockey`, captura aprovada com ressalva | `08-key-pair-vockey.png` | 8 |
| Auditoria somente leitura de 06/12/2026 (identidade, Key Pairs e recursos da conta autenticada, valores mascarados). Não comprova rotação nem revogação da chave. Ver `docs/SECURITY-INCIDENT.md` | `auditoria-aws-identity-2026-12-06.txt`, `auditoria-key-pairs-2026-12-06.txt`, `auditoria-recursos-aws-2026-12-06.txt` | n/d |
| Volume raiz padrão da AMI (8 GiB, gp3), AZs e oferta da `t3.micro` por AZ (`1a`, `1b`, `1c`, `1d`, `1f`; `1e` não apareceu) | `09-ami.txt`, `09-azs.txt`, `09-t3micro-azs.txt` | 9 |
| Versão do RDS PostgreSQL 15.19 e `gp3` | `09-rds-postgres-15.19-gp3.txt` | 9 |
| Opções orderable do RDS, versões PostgreSQL 15 e limites de `gp3` | `rds-orderable-options.png`, `rds-postgres15-versions.png`, `rds-gp3-storage-limits.png` | 9 |

Os arquivos `09-*.txt` são transcrições estruturadas dos resultados relatados, não saída bruta. A oferta da `t3.micro` não garante capacidade.

**Contagem dos arquivos PNG desta pasta (26 arquivos existentes), por situação no Git:**

| Situação no Git | Qtde | Arquivos |
|---|---|---|
| Rastreados e publicados no GitHub (commits `2fa88bf`, `063a4a4` e o commit desta atualização) | 29 | Todas as imagens não ignoradas desta pasta |
| Ignorados pelo `.gitignore` (**não são evidências versionadas**) | 3 | `ec2-key-pair.png`, `ebs-gp3-service-quota.png`, `moodle-local.png` |

As imagens foram publicadas na branch `feat/terraform-moodle-aws` e mescladas na `main` do fork. A antiga `07-aws-identify.png`, que mostra os últimos quatro dígitos da conta, continua no histórico do commit `2fa88bf`.

**Classificação das 23 imagens não ignoradas:**
- **4 aprovadas para publicação:** `15-moodle-admin-dashboard.png` (painel administrativo do Moodle), `08-instance-profile.png` (LabInstanceProfile com LabRole em JSON), `07-aws-identify-mascarada.png` e `aws-identity-mascarada-v2.png` (identidade AWS com ID da conta mascarado)
- **1 aprovada com ressalva:** `08-key-pair-vockey.png` (mostra nome do Key Pair e tipo RSA). Publicada no commit `2fa88bf`
- **18 revisadas visualmente na auditoria final, sem credenciais, tokens ou dados pessoais identificados:** `docker-build-image.png`, `docker-compose-up.png`, `ec2-ami-details.png`, `ec2-availability-zones.png`, `ec2-available-amis.png`, `ec2-default-vpc-route-table.png`, `ec2-default-vpc-subnets.png`, `ec2-ebs-support.png`, `ec2-instance-specifications.png`, `ec2-instance-type.png`, `health-check.png`, `kiro-workflow.png`, `pytest-resumo.png`, `rds-gp3-storage-limits.png`, `rds-orderable-options.png`, `rds-postgres15-versions.png`, `terraform-fmt.png`, `terraform-validate.png`. Todas publicadas no commit `063a4a4`

**Arquivos ignorados (preservados localmente, não recomendados para commit):**
- `ec2-key-pair.png`: exibe o KeyPairId completo. Substituída por `08-key-pair-vockey.png`
- `ebs-gp3-service-quota.png`: captura truncada e inconclusiva
- `moodle-local.png`: exibe um nome pessoal na saudação do Moodle. Não existe versão mascarada. O painel administrativo sem dado pessoal está em `15-moodle-admin-dashboard.png`

**Arquivo removido da entrega:** `07-aws-identify.png` consta no commit `2fa88bf` e foi removida no commit `063a4a4`. Inspeção de 06/12/2026, feita em cópia temporária já removida: mostra o cabeçalho "VALIDACAO AWS LEARNER LAB", a versão do AWS CLI, a role `voclabs` e os **últimos quatro dígitos da conta visíveis**. Não mostra credenciais, token, nome nem ARN. **Não é a captura sensível antiga**, que era `aws-cli-identity.png` e não aparece no histórico Git. `07-aws-identify-mascarada.png` é a mesma captura com a conta coberta, por isso a imagem foi descartada da entrega. Ela continua no histórico publicado do commit `2fa88bf`, porque o histórico não foi reescrito.

| Validação | Arquivo | Observações |
|---|---|---|
| Painel administrativo do Moodle após login | `15-moodle-admin-dashboard.png` | Captura mostra "Welcome, Admin!" com Timeline e Calendar (December 2026). Login administrativo bem-sucedido |

## Outros registros textuais

Registros complementares desta pasta. Cada linha resume o que o próprio arquivo declara; os avisos e ressalvas escritos dentro deles continuam valendo.

| Arquivo | Conteúdo declarado | Tarefa |
|---|---|---|
| `06-docker-up-health.txt`, `06-health-check.txt` | `docker compose up -d` e `scripts/health-check.sh http://localhost:8080` em 03/12/2026 (14:58), ambos com exit code 0 | 5, 6 |
| `06-rebuild-up.txt`, `06-rebuild-verificacoes.txt`, `06-rebuild-health.txt`, `06-rebuild-observacoes.txt` | Reconstrução com `up -d --build` em 03/12/2026 (15:02), verificações (`ps`) e health check repetido depois da recriação do contêiner, com exit code 0. As observações registram que as camadas vieram do cache | 6 |
| `10-compose-sha256-al2023.txt` | Teste em **contêiner local** `amazonlinux:2023`, não em EC2 (aviso no próprio arquivo) | 10 |
| `14-buscas.txt`, `14-user-data-render.txt` | Busca estática de texto em `terraform/` e renderização do `user_data.sh` com valores fictícios. Os dois avisam que não provam segurança absoluta nem execução na EC2 | 14 |
| `16-fmt.txt`, `16b-init.txt`, `16b-validate.txt`, `16-instance-type.txt` | Recaptura estática de 03/12/2026 (17:46 a 17:47): `fmt -check` sem reformatação, `init -backend=false` reutilizando o provider, `validate` com sucesso e inspeção de texto do tipo de instância e do volume raiz | 16 |
| `16-init.txt`, `16-validate.txt`, `16-user-data.txt`, `16-networking-buscas.txt` | Saídas de `init`, `validate` ("Success!"), `bash -n` do `user_data.sh` (exit code 0) e busca por `aws_nat_gateway`/`aws_eip` (nenhuma ocorrência) | 16 |

`16-terraform-estatica.txt` existe só localmente e é ignorado pelo Git, por conter dados do computador local.

## Implantação e validação na AWS

Registros de dezembro de 2026, sem reverificação em 06/12/2026. Nessa data, os recursos do estado Terraform não foram localizados na conta AWS autenticada, que difere da conta registrada no estado.

| Atividade | Resultado | Arquivo | Observações |
|---|---|---|---|
| `terraform apply` | Recursos provisionados em `us-east-1` | (sem captura completa) | EC2 `t3.micro` em estado `running`, Amazon Linux 2023 |
| Container Moodle na EC2 | Container `moodle` rodando, imagem `moodle-prod:local`, porta 80 exposta | (logs SSH não salvos) | Validado por SSH e `docker ps` |
| Correção do `wwwroot` | `$CFG->wwwroot` atualizado para DNS público atual da EC2 | (sem captura) | Backup criado: `config.php.bak` |
| Teste HTTP local na EC2 | `curl -I http://localhost` retornou HTTP 303, `Location` apontando para DNS público correto | (sem captura) | Redirecionamento funcionando |
| Acesso via navegador | Moodle carregado pelo DNS público da EC2 | `15-moodle-admin-dashboard.png` | Interface funcional |
| Login administrativo | Login bem-sucedido com credenciais de admin | `15-moodle-admin-dashboard.png` | Painel mostra "Welcome, Admin!" com Timeline e Calendar |

## Lacunas e ressalvas (não ocultas)

| Item | Situação |
|---|---|
| `terraform plan` | **Não foi executado previamente ao apply**. Sem evidência textual |
| `terraform destroy` | **Executado em 07/12/2026** para a reimplantação (21 destruídos, conferido na AWS). A situação da primeira implantação, na conta original, continua não confirmada |
| Logs completos do `terraform apply` | **Não salvos**. Apenas resultados observados |
| Logs do `user_data.sh` | **Não capturados**. Verificação feita por SSH após boot |
| `user_data.sh` | **Executado na EC2** durante o boot. Container Moodle validado rodando |
| Evidências textuais do `apply` | **Não capturadas**. Apenas observações visuais registradas |
| Health check externo (`health-check.sh`) na EC2 | **Executado em 07/12/2026** na reimplantação: exit 0 localmente e `Moodle Health Check` #2 com sucesso no GitHub |
| Chave SSH RSA exposta | Segundo o registro do incidente, a chave deve ser considerada comprometida. Rotação e revogação **não comprovadas**; logs SSH e situação da instância original **não verificáveis**; risco residual indeterminado. Ver `../SECURITY-INCIDENT.md`. Não há evidência de acesso não autorizado |
| `aws-cli-identity.png` (antiga, tarefa 7) | Captura antiga **sensível** (ID da conta, nome, possível fragmento de token), segundo o registro da Spec. Não existe mais e não aparece no histórico Git. Não deve voltar nem ser commitada. Foi substituída por `07-aws-identify.png` (conta com últimos dígitos visíveis, hoje removida do diretório) e depois pelas capturas mascaradas `07-aws-identify-mascarada.png` e `aws-identity-mascarada-v2.png` |
| `07-aws-identify-mascarada.png` e `aws-identity-mascarada-v2.png` | **Aprovadas para publicação.** `07-aws-identify-mascarada.png` mostra a validação (AWS CLI, role `voclabs`) com a conta coberta. `aws-identity-mascarada-v2.png` mostra a checagem do arquivo de credenciais (valores `<oculto>`) e a validação com a conta coberta; não mostra região nem role. Inspecionadas: não apresentam Access Key, Secret Access Key, Session Token, senha ou chave privada visíveis |
| `ec2-key-pair.png` (tarefa 8) | **Não aprovada** (exibe KeyPairId completo). Substituída por `08-key-pair-vockey.png` (aprovada com ressalva). Arquivo preservado, **ignorado pelo Git** e não recomendado para commit |
| `08-instance-profile.png` | **Aprovada para publicação.** Comprova execução de `aws iam get-instance-profile`, mostra Instance Profile `LabInstanceProfile` com role `LabRole` associada, retorno JSON no PowerShell. Inspecionada: não apresenta Access Key, Secret Access Key, Session Token, senha, chave privada ou ID da conta AWS visível |
| Captura anterior da `t3.medium` | Apagada por mostrar os últimos dígitos do ID da conta. Tipo descartado, sem uso na decisão final |
| `iam:GetInstanceProfile` (data source) e `iam:PassRole` | A existência do `LabInstanceProfile` está comprovada (`08-*`). Permissões só se confirmam no `plan`/`apply` |
| Evidências `terraform-*` | Anteriores à reversão da EC2 para `t3.micro` e à troca de comentários: **recapturar** `fmt`, `init`, `validate` e `user_data` |
| `ebs-gp3-service-quota.png` | Captura truncada, **não aprovada e não conclusiva**. A aceitação de gp3 de 20 GB na EC2 só se confirma no `plan`/`apply`. **Ignorada pelo Git** e não recomendada para commit |
| Volume raiz padrão da AMI (8 GiB gp3) e oferta da `t3.micro` | Comprovados em `09-ami.txt` e `09-t3micro-azs.txt` (transcrições estruturadas, não saída bruta). Oferta não garante capacidade. O volume de 20 GB e o `most_recent = true` dependem de validação posterior no `plan`/`apply` |
| 1ª execução do `terraform init` | Saída não capturada (o arquivo registra a reutilização do provider) |
| Build Docker | Usou cache; não prova build do zero |
| Health check | Anterior à recriação do contêiner; não repetido |
| `.txt` do Docker | Codificação de `docker-local.txt` e dos `06-*.txt` corrigida em 06/12/2026, sem mudança de conteúdo. Os logs textuais de `build` e `up -d` de 25/11/2026 foram descartados por corrupção; restam as capturas `docker-build-image.png` e `docker-compose-up.png`. O ruído `NativeCommandError` do PowerShell foi mantido |
| Workflows no GitHub Actions | `terraform-validate` (#3 e #4) e `terraform-plan` (#2) executados com sucesso no fork em 07/12/2026 (`ci-github-actions-2026-12-07.txt`). O plan usa estado vazio e não cria recursos. `docker-lint` passou (#2). O `health-check` passou na execução #2, com a EC2 da reimplantação |
| Estimativa de custo | Link da calculadora é a evidência; não há captura da tela de resumo |
