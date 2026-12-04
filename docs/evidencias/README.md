# Índice de evidências

Cada linha liga uma atividade a um arquivo desta pasta. Os arquivos originais não foram alterados. "Tarefa" refere-se à numeração de `.kiro/specs/moodle-aws/tasks.md`. Esse índice descreve apenas o que existe; um arquivo listado como "ressalva" não prova mais do que está escrito.

## Docker local

| Atividade | Comando | Resultado | Arquivo | Tarefa |
|---|---|---|---|---|
| Validar o compose | `docker compose ... config` (texto do comando não gravado no arquivo) | Exit code 0 | `docker-local.txt` | 3 |
| Build da imagem | `docker compose -f docker/docker-compose.yml build` (25/11/2026 11:39) | Imagem `docker-moodle` construída. Usou cache. Linhas `NativeCommandError` são ruído do PowerShell | `03-docker-build-image.txt`, `docker-build-image.png` | 4 |
| Subir o ambiente | `docker compose -f docker/docker-compose.yml up -d` (25/11/2026 11:43) | `db` e `moodle` em execução; contêiner `moodle` recriado | `04-docker-compose-up.txt`, `docker-compose-up.png` | 4 |
| Estado dos contêineres | `docker compose -f docker/docker-compose.yml ps` | `docker-db-1` saudável; `docker-moodle-1` ativo, porta 8080→80. Captura de 26/11/2026 16:55 | `print-docker-ps.png`, `docker-local.txt` | 4 |
| Moodle no navegador | acesso a `http://localhost:8080` | Moodle local acessível | `moodle-local.png` | 4 |
| Health check | `scripts/health-check.sh http://localhost:8080` (24/11/2026) | Aprovado. **Anterior à recriação do contêiner de 25/11** | `health-check.png` | 5 |

## Testes do repositório

| Atividade | Comando | Resultado | Arquivo | Tarefa |
|---|---|---|---|---|
| Testes automatizados | `pytest` (comando exato visível só no topo da captura completa) | 64 passed em 8,63 s | `pytest-resumo.png` | (suporte) |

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
| Identidade (região `us-east-1`, role `voclabs`), captura aprovada | `07-aws-identify.png`, `07-aws-identity-validacao.txt` (registro textual mascarado) | 7 |
| `LabInstanceProfile` com a role `LabRole`, captura aprovada | `08-instance-profile.png`, `08-instance-profile-vockey.txt` | 8 |
| Key pair `vockey`, captura aprovada | `08-key-pair-vockey.png` | 8 |
| Volume raiz padrão da AMI (8 GiB, gp3), AZs e oferta da `t3.micro` por AZ (`1a`, `1b`, `1c`, `1d`, `1f`; `1e` não apareceu) | `09-ami.txt`, `09-azs.txt`, `09-t3micro-azs.txt` | 9 |
| Versão do RDS PostgreSQL 15.19 e `gp3` | `09-rds-postgres-15.19-gp3.txt` | 9 |

Os arquivos `09-*.txt` são transcrições estruturadas dos resultados relatados, não saída bruta. A oferta da `t3.micro` não garante capacidade.

Contagem dos 26 PNGs: 3 aprovadas (`07-aws-identify.png`, `08-instance-profile.png`, `08-key-pair-vockey.png`); 2 não aprovadas (`ec2-key-pair.png` e `ebs-gp3-service-quota.png`); 21 sem revisão registrada. `ec2-key-pair.png` exibe o KeyPairId, foi substituída por `08-key-pair-vockey.png`, fica preservada na pasta e **não é recomendada para commit**.
| Opções orderable do RDS, versões PostgreSQL 15 e limites de `gp3` | `rds-orderable-options.png`, `rds-postgres15-versions.png`, `rds-gp3-storage-limits.png` | 9 |

## Lacunas e ressalvas (não ocultas)

| Item | Situação |
|---|---|
| `terraform plan`, `apply`, `destroy` | **Não executados**. Sem evidência, pois não houve execução |
| Moodle na AWS e health check na EC2 | **Não executados** |
| `user_data.sh` | Verificado só por `validate`; nunca rodou numa EC2 |
| `aws-cli-identity.png` (tarefa 7) | Captura antiga **sensível** (ID da conta, nome, possível fragmento de token). Não existe mais nesta pasta e **não deve voltar nem ser commitada**. Substituída pela captura aprovada `07-aws-identify.png` |
| `ec2-key-pair.png` (tarefa 8) | **Não aprovada** (exibe KeyPairId). Substituída por `08-key-pair-vockey.png`. Arquivo preservado, **não recomendado para commit** |
| Captura anterior da `t3.medium` | Apagada por mostrar os últimos dígitos do ID da conta. Tipo descartado, sem uso na decisão final |
| `iam:GetInstanceProfile` (data source) e `iam:PassRole` | A existência do `LabInstanceProfile` está comprovada (`08-*`). Permissões só se confirmam no `plan`/`apply` |
| Evidências `terraform-*` | Anteriores à reversão da EC2 para `t3.micro` e à troca de comentários: **recapturar** `fmt`, `init`, `validate` e `user_data` |
| `ebs-gp3-service-quota.png` | Captura truncada, **não conclusiva**. A aceitação de gp3 de 20 GB na EC2 só se confirma no `plan`/`apply` |
| Volume raiz padrão da AMI (8 GiB gp3) e oferta da `t3.micro` | Comprovados em `09-ami.txt` e `09-t3micro-azs.txt` (transcrições estruturadas, não saída bruta). Oferta não garante capacidade. O volume de 20 GB e o `most_recent = true` dependem de validação posterior no `plan`/`apply` |
| 1ª execução do `terraform init` | Saída não capturada (o arquivo registra a reutilização do provider) |
| Build Docker | Usou cache; não prova build do zero |
| Health check | Anterior à recriação do contêiner; não repetido |
| `.txt` do Docker | Codificação mista UTF-8/UTF-16 e ruído `NativeCommandError` (não alterados) |
| Workflows no GitHub Actions (`terraform-validate`, `docker-lint`, plan) | Sem evidência de execução; o `terraform-plan.yml` está implementado, mas nunca rodou no GitHub |
| Estimativa de custo | Link da calculadora é a evidência; não há captura da tela de resumo |
