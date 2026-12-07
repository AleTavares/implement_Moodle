# Requisitos: Moodle Docker AWS Challenge

## Introdução

Provisionar, com Terraform, a infraestrutura AWS necessária para executar o Moodle 4.1+ em Docker, usando PostgreSQL 15 (RDS), e validar o mesmo Moodle localmente com Docker Compose. O ambiente de nuvem é o AWS Learner Lab (AWS Academy), região `us-east-1`. O desenvolvimento é individual.

Precedência das fontes: (1) orientações da prova prática do professor, (2) decisões registradas neste documento, (3) documentação do template (`CHALLENGE.md`, `docs/`). Onde o template diverge da prova, vale a prova. Divergências conhecidas estão na seção "Divergências e pendências".

Este documento não declara que nenhum recurso AWS foi criado. Até hoje só foram feitas **consultas somente leitura** ao Learner Lab. **Disponibilidade consultada não é provisionamento bem-sucedido.**

## Glossário

- **Learner Lab**: ambiente AWS Academy com credenciais temporárias (aprox. 4 horas) e permissões restritas.
- **LabInstanceProfile**: instance profile pré-existente no Learner Lab, associado ao `LabRole`, usado pela EC2. O template cita `LabRole`; a prova exige `LabInstanceProfile`.
- **Sistema**: o conjunto formado pelo código Terraform, `user_data.sh`, workflows e documentação deste repositório.
- **Consulta somente leitura**: comando `describe-*`, `get-*`, `list-*` que não cria, altera nem exclui recursos.

## Legenda

- **[PROVA]**: exigência da prova do professor. Não é negociável.
- **[DECISÃO]**: escolha técnica do projeto, dentro do que a prova permite.
- **[CONFIRMAR]**: depende de verificação ainda não concluída. O responsável e o momento estão em `tasks.md`.
- **[CONSULTADO]**: confirmado por consulta somente leitura. Não prova que o recurso foi criado ou aceito pelo Lab.

---

## 1. Infraestrutura AWS

### R1. Região e restrições do Learner Lab [PROVA]
1. O Sistema deve criar todos os recursos AWS em `us-east-1`. [CONSULTADO: a região configurada na CLI é `us-east-1`.]
2. O Sistema não deve declarar recursos `aws_iam_*`, `aws_route53_*`, `aws_acm_*` nem `aws_cloudfront_*`.
3. O Sistema deve fixar o provider AWS em `~> 5.0` e exigir Terraform na versão mínima 1.5 (`required_version = ">= 1.5"`) em `terraform/versions.tf`.

### R2. Networking [PROVA]
1. O Sistema deve criar uma VPC com DNS hostnames habilitado.
2. O Sistema deve criar duas subnets públicas e duas subnets privadas, distribuídas em pelo menos duas Availability Zones distintas. As AZs `us-east-1a` e `us-east-1b` estão disponíveis. [CONSULTADO: 6 AZs disponíveis em `us-east-1`.]
3. O Sistema deve criar um Internet Gateway associado à VPC.
4. O Sistema deve criar uma route table pública com a rota `0.0.0.0/0` para o Internet Gateway, associada **às duas** subnets públicas.
5. O Sistema deve criar uma route table privada, sem rota para a internet, associada **às duas** subnets privadas.
6. O Sistema não deve criar NAT Gateway nem Elastic IP. [DECISÃO]
7. O Sistema deve criar um Security Group para a EC2 e outro para o RDS.

### R3. Security Groups [PROVA]
1. O Security Group da EC2 deve permitir entrada TCP 80 de `0.0.0.0/0`.
2. O Security Group da EC2 deve permitir entrada TCP 22 somente a partir de `ssh_allowed_cidr`, que deve ser um `/32` com o IP do operador, informado por `TF_VAR_ssh_allowed_cidr` e nunca gravado no repositório.
3. Se `ssh_allowed_cidr` for `0.0.0.0/0`, o Sistema deve rejeitar o valor por validação da variável. [DECISÃO]
4. O Security Group do RDS deve permitir entrada TCP 5432 somente a partir do Security Group da EC2.
5. O Security Group do RDS não deve conter nenhuma regra com origem `0.0.0.0/0`.
6. Os Security Groups recebem o `Name` `sg-app` (EC2) e `sg-db` (RDS), nomes usados na prova.

### R4. Compute [PROVA]
1. O Sistema deve criar uma instância EC2 do tipo `t3.micro` com Amazon Linux 2023, em uma subnet pública, com IP público. [DECISÃO: orientação do professor para o módulo compute. O template, a rubrica e `docs/architecture.md` citam `t3.medium`; divergência P1 reaberta.] [CONSULTADO: as capturas `ec2-instance-type.png` e `ec2-instance-specifications.png` mostram a `t3.micro` em `us-east-1` (2 vCPU, 1024 MiB, x86_64), consultada por região, **não por AZ**.]
2. A instância deve usar o instance profile existente `LabInstanceProfile`, obtido por `data "aws_iam_instance_profile"`, sem criar nenhum recurso IAM. [CONSULTADO: a aluna validou, por consulta somente leitura, que o `LabInstanceProfile` existe e está associado ao `LabRole`. **O arquivo de evidência dessa consulta ainda não existe.** Que o data source seja permitido (`iam:GetInstanceProfile`) só se confirma no `plan`, e que a associação à instância seja aceita (`iam:PassRole`) só se confirma no `apply`. **[CONFIRMAR, Learner Lab]**]
3. A instância deve usar o key pair `vockey`, disponibilizado pelo Learner Lab, informado pela variável `key_name`, sem `aws_key_pair`. [CONSULTADO: `vockey`, tipo `rsa`.]
4. O Sistema deve obter a AMI por `data "aws_ami"`, com owner `amazon` e filtro de nome que **fixa o kernel 6.1** (`al2023-ami-2023.*-kernel-6.1-x86_64`), porque existem variantes com kernel 6.12 e 6.18. [DECISÃO] [CONSULTADO: a AMI `ami-062caee4b7b602eb0` (`al2023-ami-2023.12.20261120.0-kernel-6.1-x86_64`, x86_64, `hvm`, `ebs`, `available`) foi identificada como referência validada. O data source pode resolver outra AMI mais nova com o mesmo padrão, e o ID resolvido deve ser registrado no plan.] [CONFIRMAR: permissão `ec2:DescribeImages` no `plan`.]
5. A instância deve ter o IMDSv2 exigido (`http_tokens = "required"`). [DECISÃO]
6. O volume raiz (EBS) deve ser `gp3`, criptografado, com tamanho definido pela variável `root_volume_size`, padrão **20 GB** (mínimo aceito: 16 GB). [DECISÃO]
   - Dimensionamento (estimativa, não medição): sistema operacional AL2023 cerca de 3 GB; Docker Engine, imagem base `php:8.1-apache` e camadas do build com dependências de compilação cerca de 4 GB; código do Moodle cerca de 0,5 GB; swap de 2 GB; `moodledata`, logs e margem cerca de 2 GB. Soma: cerca de 11,5 GB, arredondada com folga para 20 GB.
   - [CONSULTADO: o volume raiz **padrão** da AMI `ami-062caee4b7b602eb0` é de **8 GiB**, `gp3`, `/dev/xvda`, `DeleteOnTermination = true`, conforme `docs/evidencias/09-ami.txt` (transcrição estruturada do resultado relatado, não saída bruta). O `root_volume_size` de 20 GB, o `most_recent = true` do data source e a AMI efetivamente resolvida dependem de validação posterior no `plan`/`apply`.]
   - **[CONFIRMAR, pendente]** que o Learner Lab aceita um volume gp3 de 20 GB **e a criptografia do volume** para a EC2. A consulta de cotas (`ebs-gp3-service-quota.png`) está truncada e não prova isso. [CONSULTADO: a instância suporta criptografia EBS.] A confirmação real só ocorre no `plan`/`apply`.

### R5. Database [PROVA]
1. O Sistema deve criar um RDS PostgreSQL com engine `postgres` e classe `db.t3.micro`. A versão pretendida é **`15.19`** (`engine_version = "15.19"`), revisável se a disponibilidade mudar antes do `apply`. [CONSULTADO: as versões 15.13 a 15.19 estão disponíveis; `db.t3.micro` aceita 15.19 com armazenamento gp2, gp3, io1 e io2 e é capaz de Multi-AZ.] Isso não prova que o RDS será criado.
2. O RDS deve ter `publicly_accessible = false`.
3. O RDS deve usar um `aws_db_subnet_group` com as duas subnets privadas, em duas AZs distintas.
4. O RDS deve ficar associado somente ao Security Group do RDS (R3.4).
5. O RDS deve usar `storage_type = "gp3"`, `allocated_storage = 20`, armazenamento criptografado e Multi-AZ desligado. [DECISÃO] [CONSULTADO: gp3 para `db.t3.micro` 15.19 com mínimo de 20 GiB e máximo de 6144 GiB.] [CONFIRMAR: aceitação pelo Learner Lab no `plan`/`apply`.]
6. O RDS deve usar `skip_final_snapshot = true` para permitir `terraform destroy` no ambiente de estudo. [DECISÃO]
7. O módulo `database` deve expor como outputs host, porta, nome do banco e usuário, e a senha com `sensitive = true`. [PROVA]

### R6. Outputs [PROVA]
O módulo raiz deve exportar `ec2_public_dns`, `rds_endpoint` e `vpc_id`.

---

## 2. Terraform

### R7. Estrutura e qualidade [PROVA]
1. O Sistema deve conter `terraform/versions.tf`, `main.tf`, `variables.tf` e `outputs.tf`.
2. O Sistema deve conter os módulos `networking`, `compute` e `database`, cada um com `main.tf`, `variables.tf` e `outputs.tf`, sem misturar responsabilidades: rede e Security Groups em `networking`, instância e `user_data` em `compute`, banco e subnet group em `database`.
3. O módulo `compute` deve conter `user_data.sh` renderizado por `templatefile()`.
4. `terraform fmt -check -recursive` e `terraform validate` devem passar sem erros.
5. `terraform plan` deve concluir sem erros quando executado com credenciais válidas do Learner Lab.
6. O arquivo `.terraform.lock.hcl` deve ser versionado. [DECISÃO]

### R8. Estado [DECISÃO]
O Sistema deve usar backend local. O uso de S3 e DynamoDB fica fora do escopo por dependência de permissões do Learner Lab. [CONFIRMAR, se for reconsiderado]

---

## 3. user_data e implantação do Moodle

### R9. Inicialização da EC2 [PROVA]
1. Quando a instância iniciar, o `user_data.sh` deve instalar Docker 24 ou superior e o Docker Compose v2. Parcialmente confirmado: o pacote docker 25.0.18 foi identificado no contêiner local Amazon Linux 2023 testado em 03/12/2026, atendendo ao mínimo 24. A versão efetiva na EC2 ainda depende de validação durante o apply.
2. Quando a instalação terminar, o `user_data.sh` deve subir o Moodle com `docker compose up -d`.
3. O Moodle na EC2 deve usar o RDS como banco, não um PostgreSQL local.
4. O Moodle deve responder HTTP na porta 80 do DNS público da EC2, se o deploy for realizado (opcional pela prova, R24).
5. O `user_data.sh` deve ser idempotente o suficiente para uma segunda execução não corromper a instalação. [DECISÃO]

### R10. Decisões de implantação [DECISÃO]
1. O `user_data.sh` deve obter o código com `git clone` do repositório público, sem token.
2. O `user_data.sh` deve criar swap de 2 GB antes do build, pois a `t3.micro` tem 1 GiB de RAM e o swap é necessário para o build e a instalação.
3. O `user_data.sh` deve aguardar o RDS aceitar conexões antes de instalar o Moodle.
4. A instalação do Moodle deve ser feita por CLI (`admin/cli/install.php`), sem o instalador web.
5. A URL do site (`wwwroot`) deve ser derivada do DNS público da instância, obtido via IMDSv2.
6. O `user_data.sh` não deve registrar em logs a senha do banco nem a senha administrativa do Moodle.
7. O compose usado na EC2 não deve incluir serviço de banco e não substitui o `docker/docker-compose.yml` original.
8. **Fim de linha.** O `user_data.sh` e qualquer `*.sh` ou `*.tftpl` devem usar LF. O repositório define isso em `.gitattributes` (`*.sh text eol=lf` e `*.tftpl text eol=lf`). Motivo: no Windows com `core.autocrlf=true`, os arquivos ficavam em CRLF no disco. O `templatefile()` lê o arquivo do disco, e um `\r` no script quebra o `set -euo pipefail` e os comandos na EC2. O `user_data.sh` renderizado deve ser verificado quanto à ausência de `\r` antes do apply.
9. **Dependência de publicação antes do deploy.** Como a EC2 faz `git clone` do repositório público, tudo de que o deploy depende (em especial o `docker/Dockerfile` com `pgsql` e o `.gitattributes`) deve estar **commitado, enviado e conferido no GitHub, na referência `repo_ref`, antes do `terraform apply`**. Alterações só no disco local não chegam à EC2. A sequência obrigatória está em R24.
10. **Instalação do Docker Compose v2.** A decisão técnica está proposta em `design.md` (seção 7.1) e foi **parcialmente verificada** em contêiner local Amazon Linux 2023 (03/12/2026, `docs/evidencias/10-compose-sha256-al2023.txt`, não em EC2): a release v5.7.2, o asset `docker-compose-linux-x86_64` e a lógica de integridade SHA-256 foram confirmados. **Pendente:** validar na EC2 o `user_data.sh` completo e o `docker compose` em modo plugin (tarefa 10).

---

## 4. Docker local e Moodle

### R11. Ambiente local [PROVA]
1. Quando o usuário executar `docker compose up -d` a partir do template, o Sistema deve subir o Moodle em `http://localhost:8080` com PostgreSQL 15.
2. Os dados devem persistir em volumes nomeados.
3. O `docker compose config --quiet` deve passar.
4. **Caminho real do script de health check:** `scripts/health-check.sh`, confirmado no repositório. Não existe `health-check.sh` na raiz. O workflow `health-check.yml` e os documentos usam esse mesmo caminho.

### R12. Preservação do Docker [DECISÃO]
1. O Sistema deve preservar `docker/Dockerfile`, `docker/docker-compose.yml` e `docker/.env.example`, alterando-os somente quando necessário para cumprir R11.
2. Toda alteração nesses arquivos deve ser justificada por uma falha reproduzida e **ser autorizada antes de ser feita**. Alterações adicionais continuam dependendo de autorização explícita da aluna.
3. O `docker-compose.yml` não deve conter credenciais em texto literal.
4. **Registro da alteração funcional no `docker/Dockerfile` (revisão de `git diff`):** a única alteração **funcional** é a inclusão da extensão `pgsql` em `docker-php-ext-install`, com um comentário de uma linha. Ela foi **necessária**: o Moodle usa o driver nativo `pgsql`, e o Dockerfile original só instalava `pdo_pgsql`. Foi **validada** localmente: a extensão está carregada no contêiner e o Moodle foi instalado e funciona em `http://localhost:8080`. Essa alteração **deve ser preservada** e não deve ser revertida.
5. **Alterações apenas estéticas** (registradas separadamente, sem efeito funcional): uma linha em branco no início do arquivo; reindentação do comentário da URL e dos 4 exemplos comentados de extensões opcionais; encurtamento ou remoção de comentários explicativos (motivo de `max_input_vars`, local da extração do código, justificativa do `moodledata`, do symlink, do `rewrite`, do VirtualHost e da porta). Nenhum comando do Dockerfile mudou além do `pgsql`. Elas **não serão revertidas nem ampliadas** nesta fase. Reverter ou manter exige decisão da aluna (R12.2), assim como a confirmação de autoria (decisão D9 em `tasks.md`, tarefa 6).
6. A falha do Dockerfile original (sem `pgsql`) **não foi capturada** em evidência. A captura da falha é opcional (E2).

### R13. Problemas conhecidos a validar
Estado dos itens:
1. A extensão PHP `pgsql` ausente: **tratado** (R12.4). Evidência: `docker/Dockerfile` lista `pgsql` no `docker-php-ext-install`, e o build de 25/11/2026 concluiu (`docker-build-image.png`). O log textual desse build, que também listava `pgsql`, foi descartado por corrupção de codificação.
2. As variáveis `MOODLE_DATABASE_*` do compose não são lidas pela imagem `php:8.1-apache`: **confirmado pela leitura dos arquivos**, que não têm `ENTRYPOINT`, `CMD` nem script que as leia. O Moodle local foi instalado pelo instalador web, que gerou o `config.php`. Isso é inofensivo localmente e **relevante para a EC2**: lá a instalação deve ser não interativa, por CLI (R10.4), com os parâmetros de conexão com o RDS informados **explicitamente** ao `install.php`, e não por variáveis `MOODLE_DATABASE_*`.
3. **`.env` versus `env_file`: confirmado.** Os dois mecanismos são distintos. O arquivo `docker/.env` (diretório do projeto Compose) alimenta **apenas a interpolação** `${...}` do `docker-compose.yml` (o healthcheck do `db` e o bloco `environment:` do `moodle`). Já o `env_file: .env.example` injeta suas variáveis nos contêineres, independentemente de `docker/.env`. Onde o `environment:` interpolado e o `env_file` definem a mesma variável, o `environment:` prevalece. Sem o `.env`, o `docker compose config` emitia 10 avisos. Com `docker/.env` presente (cópia do `.env.example`, ignorada pelo git), o comando termina com exit 0, como mostra `docker-local.txt`. **Alterar `docker/.env` não altera as variáveis carregadas pelo `env_file`**, que aponta para `.env.example`. Em particular, mudar a senha só no `.env` não altera o `POSTGRES_PASSWORD` do banco.
4. O `hadolint` pode reportar avisos no Dockerfile: **não verificado**. Será verificado no `docker-lint.yml` (tarefa 27).

Resultados observados em consultas de análise em 24/11/2026 (Moodle `4.1.22+`, `config.php` presente, 470 tabelas, PostgreSQL 15.20 local, extensões `pgsql`, `pdo_pgsql`, `gd`, `intl`, `zip`, `sodium`, `mbstring` e `curl` carregadas): **executados, mas sem evidência salva**. Não devem ser citados como evidência entregue.

---

## 5. Segurança

### R14. Credenciais e segredos [PROVA]
1. O Sistema não deve conter credenciais, senhas ou tokens em texto literal em arquivos versionados.
2. As variáveis `db_password` e equivalentes devem usar `sensitive = true` e não ter valor padrão.
3. Valores sensíveis devem entrar por `TF_VAR_*` ou secrets do GitHub.
4. O `.gitignore` deve bloquear `.env`, `*.tfvars`, `*.tfvars.json`, `*.tfstate`, `*.tfstate.backup`, `*.tfplan`, `.terraform.tfstate.lock.info`, `.terraform/`, `.aws/credentials`, `*.pem`, `*.key`, `id_rsa` e `.kiro/settings/`, e não bloquear `.terraform.lock.hcl` nem `.kiro/specs/`.
5. Se credenciais forem expostas, o procedimento do `CHALLENGE.md` deve ser seguido (encerrar o lab e avisar o professor).
6. O Sistema deve ter uma variável `moodle_admin_password` com `sensitive = true`, **sem valor padrão**, para a senha do administrador do Moodle na EC2. O Terraform deve falhar no plan se ela não for informada.
7. A variável `moodle_admin_password` deve ter `validation` compatível com a política padrão de senhas do Moodle (mínimo de 8 caracteres, com maiúscula, minúscula, número e caractere especial). [CONFIRMAR: política efetiva da versão instalada]
8. Nenhuma senha de administrador, de banco ou token pode estar fixo em arquivo versionado: nem em `.tf`, nem em `user_data.sh`, nem em workflows, nem em documentação. O usuário administrador (`moodle_admin_user`) e o e-mail não são sensíveis e podem ter valor padrão.
9. O valor de `moodle_admin_password` deve entrar por `TF_VAR_moodle_admin_password`, definido no terminal do operador ou, no CI, gerado em tempo de execução e mascarado.
10. A senha de exemplo do `docker/.env.example` (ambiente local) não deve ser reutilizada na AWS.
11. **Conjunto de controles de segurança da arquitetura** (todos devem estar coerentes entre si e com `design.md`):
    - EC2 em subnet pública, com IP público, como único ponto de entrada.
    - RDS em subnet privada, `publicly_accessible = false`, sem rota de internet.
    - Porta 80 pública. SSH somente do `ssh_allowed_cidr` (`/32`).
    - Porta 5432 permitida somente pelo Security Group da EC2.
    - IMDSv2 obrigatório.
    - Volume EBS e armazenamento do RDS criptografados.
    - Nenhum recurso IAM criado. Uso de `LabInstanceProfile` por data source.
    - Nenhuma credencial fixa no código. Variáveis sensíveis sem valor padrão.
    - Nenhum segredo em logs, evidências ou Git. Evidências são revisadas antes de qualquer commit (R21.2).
12. **Evidência com dado sensível.** A captura `docs/evidencias/aws-cli-identity.png` mostra o Account ID, o nome da aluna e um fragmento no topo que parece parte de um valor longo (possivelmente o token). Ela é sensível, não existe mais no workspace e **não deve voltar nem ser commitada**. A recaptura foi feita e aprovada: `docs/evidencias/07-aws-identify-mascarada.png` (o nome real do arquivo usa "identify"), com o registro textual mascarado `07-aws-identity-validacao.txt`.

### R15. Riscos aceitos [DECISÃO]
Os riscos abaixo **não são eliminados** pela arquitetura. Ficam aceitos no escopo educacional e devem ser descritos em `docs/architecture-design.md`:
1. A senha do banco e a senha administrativa do Moodle aparecem no `terraform.tfstate` (local, não versionado) e no `user_data`, que é acessível pelos metadados da instância (protegidos por IMDSv2) e, na EC2, fica gravado em arquivos de cloud-init legíveis por administradores.
2. Os mesmos valores chegam ao contêiner do Moodle por **variáveis de ambiente** e podem ser lidos por quem tem acesso ao Docker na EC2 (por exemplo `docker inspect`) e, durante a instalação, pela lista de processos.
3. O tráfego é HTTP sem TLS (sem ACM no Lab).
4. O tfstate local pode conter outros valores sensíveis e não tem lock nem backup remoto.

---

## 6. CI/CD

### R16. Terraform Plan [PROVA]
1. Quando houver Pull Request para `main` (`pull_request`) ou execução manual (`workflow_dispatch`), o `terraform-plan.yml` deve executar `terraform init`, `fmt -check`, `validate` e `plan`.
2. O workflow deve autenticar com os três secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN`.
3. O workflow deve usar `aws-region: us-east-1`.
4. Todo step com `run:` deve ter `name:`.
5. O workflow não deve imprimir segredos nos logs.
6. Quando o gatilho for `pull_request`, o workflow deve publicar o resultado do `terraform plan` como comentário no próprio Pull Request.
7. O comentário deve ser publicado com o `GITHUB_TOKEN` padrão (sem token pessoal), com as **permissões mínimas** `contents: read` e `pull-requests: write`, e nenhuma outra permissão.
8. O comentário não deve conter senhas, tokens, credenciais nem valores sensíveis. Valores marcados como `sensitive` pelo Terraform devem aparecer ocultos. Se a saída do plan expuser algum valor sensível, o comentário deve se limitar ao resumo de contagem e aos endereços dos recursos.
9. Se o `plan` falhar, o comentário deve informar a falha e o step correspondente, sem expor segredos.
10. O workflow não deve ter nenhum step de `terraform apply`, inclusive no job que publica o comentário.
11. Em execução manual (`workflow_dispatch`) não há Pull Request: o resultado fica nos logs do workflow.
12. Limitação: em Pull Request vindo de fork, o `GITHUB_TOKEN` é somente leitura e o comentário não é publicado. Esse caso deve ser registrado, não contornado com token pessoal.
13. **[AGUARDANDO RESPOSTA DO PROFESSOR]** Se o comentário do plan deve ser **atualizado** (um único comentário reaproveitado) ou **criado a cada execução**. Sem resposta, vale o padrão: um comentário novo por execução. A decisão não deve ser assumida como definitiva.

### R17. Demais workflows [PROVA]
Os workflows `terraform-validate.yml`, `docker-lint.yml` e `health-check.yml` devem executar com sucesso. O resultado só é conhecido depois da publicação: `terraform-validate.yml` e `docker-lint.yml` no Pull Request (tarefa 27), e `health-check.yml` depois do `apply`, com o DNS da EC2 como `moodle_url` (tarefa 30), porque o runner do GitHub não alcança `localhost`. O `health-check.yml` só pode ser comprovado depois do `apply` (tarefa 30). Se o deploy não for realizado, ele é registrado como "não realizado", sem declarar sucesso. O `scripts/health-check.sh` local (E13) permanece como evidência separada.

### R18. Decisões de CI [DECISÃO]
1. O workflow deve declarar `permissions: contents: read` e, para publicar o comentário (R16.6), acrescentar somente `pull-requests: write`.
2. O plan não aplica mudanças. Valores sensíveis exigidos só pelo plan podem ser gerados em tempo de execução, sem uso de segredo real.
3. As credenciais do Learner Lab expiram. Os secrets devem ser atualizados antes de cada execução.

---

## 7. Documentação

### R19. Arquitetura [PROVA, eliminatório]
1. O arquivo `docs/architecture-design.md` deve existir e ser baseado em `docs/architecture-design-template.md`.
2. Não deve restar nenhum bloco `<!-- TODO: -->`.
3. Deve conter todas as seções do template: Visão Geral, Diagrama de Arquitetura, Decisões de Design, Componentes, Segurança, Escalabilidade e Custo Estimado.
4. O diagrama deve mostrar VPC, subnets públicas e privadas, EC2, RDS, Security Groups e o fluxo Internet, IGW, EC2, RDS.
5. O conteúdo deve refletir a implementação real (`t3.micro`, 2 subnets públicas e 2 privadas, `LabInstanceProfile`), e não o texto do template.
6. A estimativa de custo deve incluir o link da AWS Pricing Calculator.
7. A seção de segurança deve registrar os riscos aceitos de R15, sem declará-los eliminados.

---

## 8. Kiro

### R20. Spec e Workflow [PROVA]
1. A Spec deve existir em `.kiro/specs/moodle-aws/` com `requirements.md`, `design.md` e `tasks.md`, e ser versionada. Também deve existir a Spec do módulo `networking`, em `.kiro/specs/networking/`, com `requirements.md`, `design.md` e `tasks.md` (tarefa 35), exigência da prova (Entregável 5). A aprovação da Spec é **da aluna**. Esta Spec foi aprovada pela aluna em 25/11/2026.
2. A prova exige a **execução real de pelo menos um Kiro Workflow, pelo recurso Workflows do Kiro (Kiro IDE)**, com a execução documentada. **Hooks do Kiro, a execução de tarefas da Spec e comandos soltos no terminal não substituem essa exigência.** O formato da receita e o local da evidência estão em `tasks.md`, tarefa 22.
3. A documentação do workflow deve descrever o que foi executado, as saídas reais, data e hora, os arquivos criados ou alterados e as falhas encontradas.

---

## 9. Testes, evidências e ordem de execução

### R21. Evidências [PROVA]
1. O projeto deve registrar saídas reais de: `docker compose config`, `docker compose up`, `scripts/health-check.sh`, `terraform fmt`, `terraform validate`, `terraform plan`, `pytest` e das execuções do GitHub Actions. A prova exige captura de tela (screenshot) de: Moodle local com o status dos containers, terraform fmt, validate e plan, pytest -v, execução do workflow na aba Actions e Kiro Workflow. Os arquivos .txt são apoio, não substituem a captura.
2. As evidências não devem conter credenciais, tokens ou senhas.
3. O projeto não deve registrar como executado nada que não foi executado. Evidência deve ter arquivo salvo; "executado, mas sem evidência salva" é uma situação distinta.
4. Se `terraform apply` for realizado (se o deploy for realizado, opcional pela prova, R24), deve ter autorização explícita, ser executado pela aluna, com aviso do Kiro (ver Regras gerais em `tasks.md`), e ser seguido de `scripts/health-check.sh`, registro das evidências e `terraform destroy`.

### R22. Testes existentes [DECISÃO]
Os testes de `tests/` devem passar ao final, conforme a seção de pendências. A decisão sobre `tests/test_todo_comments.py` (P6) deve preceder a criação dos arquivos de `terraform/` afetados por ele.

### R23. Comunicação e registros para o professor [PROVA]
1. Sempre que uma etapa exigir registrar, documentar, comprovar ou apresentar informação ao professor, isso deve ser **sinalizado explicitamente antes de avançar** para a etapa seguinte.
2. Deve haver aviso quando for necessário produzir evidências, capturas de tela, relatórios, explicações, links ou registros de execução. O `entrega.md` não é atualizado no fork do projeto: ele é criado só na tarefa 34, no repositório da disciplina.
3. O aviso deve informar exatamente **o que** registrar, **em qual arquivo ou local** e **em qual momento**.
4. Uma etapa não deve ser considerada concluída enquanto uma evidência obrigatória da prova estiver pendente.
5. Havendo dúvida sobre o que o professor exige, a dúvida deve ser sinalizada e a confirmação solicitada **antes** de assumir uma interpretação.
6. Deve existir uma lista das pendências de entrega ao professor, mantida durante todo o desenvolvimento (em `tasks.md`, seção "Pendências de entrega ao professor").
7. Não se deve inventar evidências nem declarar que algo foi executado sem confirmação.
8. Nenhuma mensagem ao professor deve ser enviada em nome da aluna. Textos para o professor podem ser redigidos como rascunho, e o envio é feito pela aluna.
9. Os critérios originais da prova não devem ser alterados. Interpretações e divergências são apenas registradas para decisão.
10. O arquivo `entrega.md` não existe no repositório atual. Conforme a prova, ele é criado somente no fork do repositório da disciplina, em `entregas/provaSegundoBi/SEU-RA/`, contendo apenas links para as evidências do fork do projeto (tarefa 34).

### R24. Ordem de execução de publicação e implantação [PROVA, DECISÃO]
A sequência abaixo é a ordem correta **caso o deploy seja realizado**. Os passos 9 a 12 (`apply`, health check, registro das evidências e `destroy`) são condicionais à autorização da aluna e ao orçamento do Lab, e opcionais pela prova. Se não forem realizados, o passo 13 segue o passo 8. Cada passo marcado com **AUTORIZAÇÃO** só ocorre com ordem explícita da aluna, e nenhum passo é executado pelo assistente por iniciativa própria.
1. Implementação (Terraform, `user_data.sh`, workflow, documentação).
2. Validações (`fmt`, `validate`, `plan` local, `pytest`).
3. Revisão de segurança (tarefa 24).
4. Consolidação das evidências (tarefa 25).
5. **AUTORIZAÇÃO** da aluna para publicar.
6. Commit e push (tarefa 26).
7. Pull Request e execução dos workflows (tarefa 27).
8. **AUTORIZAÇÃO** para o merge e conferência do conteúdo publicado na referência `repo_ref` (tarefa 28).
9. **AUTORIZAÇÃO EXPLÍCITA** para `terraform apply`, com credenciais recém-geradas (tarefa 29). Executado pela aluna, com aviso do Kiro (ver Regras gerais em `tasks.md`).
10. Health check na AWS (tarefa 30).
11. Registro das evidências da implantação (tarefa 31).
12. **AUTORIZAÇÃO EXPLÍCITA** para `terraform destroy` (tarefa 32). Executado pela aluna, com aviso do Kiro (ver Regras gerais em `tasks.md`).
13. Conferência final e fechamento, com novo commit e push das evidências finais, também sob **AUTORIZAÇÃO** (tarefa 33).

Sem deploy, a entrega é considerada completa com as tarefas aplicáveis de 1 a 28, mais 33, 34 e 35 concluídas; health-check.yml (R17) e a evidência E10 ficam registrados como "não realizados", sem declarar sucesso.

---

## 10. Registro das confirmações AWS (informativo)

Origem: consultas somente leitura feitas pela aluna. Nenhuma criou, alterou ou excluiu recursos. A data e a hora das consultas **não constam das capturas**. Os arquivos estão em `docs/evidencias/`.

| Item | Resultado | Evidência | Observação |
|---|---|---|---|
| Região | `us-east-1` | `07-aws-identify-mascarada.png`, `07-aws-identity-validacao.txt` | Captura aprovada. A antiga `aws-cli-identity.png` era sensível, não existe mais e não deve ser commitada |
| Identidade STS | Role `voclabs` autenticada | `07-aws-identify-mascarada.png`, `07-aws-identity-validacao.txt` | Idem |
| `LabInstanceProfile` ↔ `LabRole` | Existe e contém a `LabRole` | `08-instance-profile.png`, `08-instance-profile-vockey.txt` | Captura aprovada. Data source e `iam:PassRole` seguem para o `plan`/`apply` |
| Key pair | `vockey`, `rsa` | `08-key-pair-vockey.png` | Captura aprovada. `ec2-key-pair.png` **não aprovada** (exibe KeyPairId), substituída; arquivo preservado, não recomendado para commit |
| AMI AL2023 | `ami-062caee4b7b602eb0`, kernel 6.1, x86_64, `available` | `ec2-available-amis.png`, `ec2-ami-details.png` | Existem variantes 6.12 e 6.18 |
| `t3.micro` | Oferecido em `us-east-1`; 2 vCPU, 1024 MiB, x86_64 | `ec2-instance-type.png`, `ec2-instance-specifications.png` | Por região, não por AZ. É o tipo final da EC2 |
| `t3.medium` | Tipo descartado; **deixa de ser pendência** | Nenhum arquivo (a captura anterior foi apagada por mostrar dígitos do ID da conta) | Sem uso na decisão final |
| EBS da `t3.micro` | Criptografia suportada; NVMe obrigatório; otimizado por padrão | `ec2-ebs-support.png` | |
| Cotas EBS | Lista truncada, sem a cota relevante | `ebs-gp3-service-quota.png` | **Não conclusiva** |
| PostgreSQL | 15.13 a 15.19 disponíveis | `rds-postgres15-versions.png` | Versão pretendida 15.19 |
| `db.t3.micro` | gp2, gp3, io1, io2; Multi-AZ possível | `rds-orderable-options.png` | |
| gp3 do RDS | 20 a 6144 GiB | `rds-gp3-storage-limits.png` | |
| Volume raiz padrão da AMI | 8 GiB, `gp3`, `/dev/xvda` | `09-ami.txt` | Transcrição estruturada do resultado relatado, não saída bruta |
| Oferta da `t3.micro` por AZ | Ofertada em `us-east-1a`, `1b`, `1c`, `1d` e `1f`; `1e` não apareceu | `09-t3micro-azs.txt` | Oferta não garante capacidade no momento da criação. Transcrição estruturada |
| AZs | 6 disponíveis (`us-east-1a` a `1f`) | `ec2-availability-zones.png`, `09-azs.txt` | |
| VPC padrão, 6 subnets, IGW, rota padrão | Existem | `ec2-default-vpc-subnets.png`, `ec2-default-vpc-route-table.png` | Informativo: o design cria uma VPC nova |
| IP público para `/32` | Identificado | Nenhum arquivo, de propósito | Dado pessoal: entra só por `TF_VAR_ssh_allowed_cidr` |

**Comprovados e retirados das pendências:** identidade (`07-aws-identify-mascarada.png`), `LabInstanceProfile` (`08-instance-profile.png`, `08-instance-profile-vockey.txt`), volume raiz padrão da AMI (8 GiB gp3, `09-ami.txt`) e oferta da `t3.micro` por AZ (`09-t3micro-azs.txt`). A oferta não garante capacidade.

**Continuam pendentes:** aceitação de gp3 de 20 GB e da criptografia para a EC2 pelo Lab; permissões `iam:GetInstanceProfile` (data source, no `plan`), `ec2:DescribeImages` (no `plan`) e `iam:PassRole` (no `apply`); validação posterior do `most_recent = true` e do volume raiz de 20 GB; e a confirmação de que o Lab permite criar VPC, subnets, IGW, Security Groups, EC2 e RDS, que só aparece no `plan`/`apply`.

---

## Divergências e pendências

| # | Tema | Template | Prova / decisão | Situação |
|---|---|---|---|---|
| P1 | Tipo da EC2 | `t3.medium` | `t3.micro` | **Divergência reaberta** em relação ao template e à rubrica (`t3.medium`), por orientação do professor para o módulo compute. `docs/architecture.md` também diz `t3.medium`. Risco: 1 GiB de RAM. Mitigação: swap de 2 GB e gp3 de 20 GB. A justificativa fica em `docs/architecture-design.md` (tarefa 21) |
| P2 | Instance profile | `LabRole` | `LabInstanceProfile` | Validado por consulta, com evidência aprovada (`08-instance-profile.png`, `08-instance-profile-vockey.txt`). Data source (`iam:GetInstanceProfile`) e `iam:PassRole` só confirmados no `plan`/`apply` |
| P3 | Subnets públicas | 1 | 2 | Docs a ajustar (tarefas 20 e 21) |
| P4 | Gatilho do plan | `workflow_dispatch` | `pull_request` e `workflow_dispatch` | Implementar na tarefa 18 |
| P5 | Secrets | 2 no `CHALLENGE.md` | 3, com `AWS_SESSION_TOKEN` | Valem os 3 |
| P6 | `tests/test_todo_comments.py` | Exige `# TODO:` em todo `.tf`, `.sh`, `.yml` e `.env.example` de `docker/` e `terraform/` (exceto `versions.tf`) | A prova exige código finalizado | **Decisão da aluna: manter o teste sem alteração e usar TODOs reais.** Cada `# TODO:` em `terraform/` descreve uma limitação real; nenhum é artificial. A resposta do professor não foi recebida; a aluna pode revisar a decisão se ele decidir diferente. Nada em `tests/` foi alterado |
| P7 | Chave SSH | `aws_key_pair` com chave própria | Chave do Learner Lab | `vockey` confirmada por consulta, com captura |
| P8 | Backend | S3 + DynamoDB sugerido | Backend local | Decisão registrada em R8 |
| P9 | Fim de linha (CRLF) | Sem `.gitattributes`. Com `core.autocrlf=true` os `.sh` ficam em CRLF no Windows e o `scripts/health-check.sh` falhava localmente (`set: pipefail: invalid option name`) | LF para `*.sh` e `*.tftpl` | `.gitattributes` criado e `scripts/health-check.sh` convertido para LF. O health check passou em 24/11/2026 (`bash scripts/health-check.sh http://localhost:8080`, exit 0). O contêiner `moodle` foi recriado em 25/11/2026, **depois** dessa execução. Uma nova execução é opcional e está pendente (E15) |
| P10 | `pgsql` e deploy | O Dockerfile original não tinha `pgsql` | `pgsql` incluído e validado localmente | A alteração está só no disco. Deve ser publicada antes do `apply` (R10.9, R24) |
| P11 | Evidência sensível | n/a | `aws-cli-identity.png` com Account ID e possível fragmento de token | Arquivo antigo, sensível e inexistente hoje: **não voltar nem commitar** (R14.12). Substituído pela captura aprovada `07-aws-identify-mascarada.png` |
| P12 | Nomes das evidências AWS | Planejados arquivos numerados de `05` a `20` | Existem 26 PNGs (5 aprovadas, sendo 4 sem ressalva (`07-aws-identify-mascarada.png`, conta coberta por tarja, sem dígitos visíveis; `aws-identity-mascarada-v2.png`, verificação do arquivo de credenciais com valores ocultos e validação da conta mascarada; `08-instance-profile.png`; `15-moodle-admin-dashboard.png`) e 1 com ressalva (`08-key-pair-vockey.png`); 3 fora da entrega e ignoradas pelo Git (`ec2-key-pair.png`, KeyPairId exposto; `ebs-gp3-service-quota.png`, truncada e não conclusiva; `moodle-local.png`, nome pessoal); 18 revisadas visualmente em 06/12/2026 sem dado sensível encontrado, sem aprovação formal registrada; detalhe em `docs/evidencias/README.md`), com nomes mistos: as aprovadas seguem numeração, exceto `aws-identity-mascarada-v2.png`, e as demais têm nomes descritivos | **[DECISÃO DA ALUNA]**: manter os nomes descritivos ou renomear (renomear exige autorização) |
| P13 | Ordem commit, push e apply | A versão anterior da Spec colocava commit e push depois do `destroy` | Publicar antes do `apply` (R24) | Corrigido nesta revisão |
| P14 | Comentário do plan no PR | n/a | Atualizar ou criar a cada execução | **[AGUARDANDO RESPOSTA DO PROFESSOR]** (R16.13) |
