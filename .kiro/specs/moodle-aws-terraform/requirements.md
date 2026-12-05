# Requirements Document

## Introduction

Este documento especifica os requisitos para a conclusão e validação do projeto **Moodle AWS Terraform**, uma implantação educacional do Moodle 4.x na AWS usando Infrastructure as Code. O projeto faz parte da disciplina de DevOps do curso de ADS da UniFAAT e utiliza o AWS Academy Learner Lab como ambiente de nuvem.

A infraestrutura Terraform é organizada nos módulos `networking`, `database` e `compute`. O projeto também possui workflows de integração contínua, testes automatizados, scripts de inicialização e documentação de arquitetura.

Os requisitos aqui documentados abrangem:

1. Verificação e remoção de marcadores `# TODO:` nos arquivos Terraform e scripts.
2. Qualidade e consistência do documento `docs/architecture-design.md`.
3. Conformidade de formatação e validação do Terraform.
4. Configuração dos GitHub Secrets necessários ao workflow `terraform-plan.yml`.
5. Manutenção dos workflows de GitHub Actions.
6. Validação do ambiente Docker local.
7. Corretude estrutural do código de inicialização da EC2.
8. Segurança e compatibilidade com as restrições do AWS Academy Learner Lab.
9. Conformidade estrutural do repositório.

A arquitetura de referência é: VPC `10.0.0.0/16` em `us-east-1`, EC2 `t3.micro` com Amazon Linux 2023 em uma das duas subnets públicas (`10.0.1.0/24` e `10.0.4.0/24`), RDS PostgreSQL 15 `db.t3.micro` nas duas subnets privadas (`10.0.2.0/24` e `10.0.3.0/24`), distribuídas em duas zonas de disponibilidade. O acesso externo à aplicação ocorre por HTTP na porta 80, via Internet Gateway.

## Glossary

- **Sistema**: conjunto de arquivos Terraform, workflows, scripts, testes e documentação do projeto.
- **Repositório**: repositório Git `Pablao02/implement_Moodle`.
- **Terraform_CLI**: ferramenta Terraform executada localmente ou via GitHub Actions.
- **Workflow**: arquivo YAML de GitHub Actions em `.github/workflows/`.
- **Módulo_Terraform**: diretório com arquivos `.tf` em `terraform/modules/{networking,compute,database}/`.
- **Health_Check**: script `scripts/health-check.sh` utilizado para verificar a disponibilidade HTTP do Moodle.
- **Architecture_Doc**: arquivo `docs/architecture-design.md`.
- **TODO_Marker**: linha de comentário `# TODO:` presente em arquivos Terraform ou scripts.
- **GitHub_Secrets**: variáveis criptografadas configuradas em Settings → Secrets and variables → Actions.
- **AWS_Learn_Lab**: ambiente AWS Academy com credenciais temporárias e permissões restritas.
- **LabInstanceProfile**: IAM Instance Profile preexistente no AWS Academy Learner Lab, referenciado por data source.
- **EC2**: instância Amazon EC2 `t3.micro` provisionada pelo módulo `compute`.
- **RDS**: instância Amazon RDS PostgreSQL 15 `db.t3.micro` provisionada pelo módulo `database`.
- **VPC**: Amazon Virtual Private Cloud com CIDR `10.0.0.0/16`.
- **SG_EC2**: Security Group da EC2 com ingresso TCP 80 e TCP 22 restrito ao CIDR autorizado.
- **SG_RDS**: Security Group do RDS com ingresso TCP 5432 somente a partir do SG_EC2.
- **User_Data**: script `terraform/modules/compute/user_data.sh` executado durante a inicialização da EC2.
- **docker-compose.aws.yml**: arquivo utilizado para iniciar o Moodle na EC2.
- **Moodle**: aplicação LMS versão 4.x executada em contêineres Docker.
- **Pretty_Printer**: ferramenta de formatação de código, como `terraform fmt`.

---

## Requirements

### Requisito 1: Remoção dos Marcadores TODO nos Arquivos Terraform

**User Story:** Como estudante entregando o projeto, quero que os comentários `# TODO:` sejam removidos dos arquivos Terraform e scripts, para que o repositório entregue reflita uma implementação finalizada.

**Status:** Pendente de verificação final.

#### Critérios de Aceitação

1. THE Sistema SHALL não conter linhas com o padrão `# TODO:` nos arquivos `.tf` dentro de `terraform/`.
2. THE Sistema SHALL não conter linhas com o padrão `# TODO:` no arquivo `terraform/modules/compute/user_data.sh`.
3. WHEN o comando de busca por `# TODO:` é executado nos arquivos Terraform e scripts, THE Sistema SHALL retornar saída vazia caso não existam marcadores pendentes.
4. WHEN os TODO_Markers são removidos, THE Sistema SHALL preservar todo o código funcional presente nos arquivos.
5. THE Sistema SHALL manter comentários explicativos que não sejam TODO_Markers.

---

### Requisito 2: Qualidade do Documento de Arquitetura

**User Story:** Como estudante, quero que o arquivo `docs/architecture-design.md` esteja completo e consistente com o código real, para atender ao critério de arquitetura da rubrica de avaliação.

**Status:** Implementado; revisão de consistência realizada.

#### Critérios de Aceitação

1. THE Architecture_Doc SHALL existir no caminho `docs/architecture-design.md`.
2. THE Architecture_Doc SHALL não conter blocos pendentes com o padrão `<!-- TODO:`.
3. THE Architecture_Doc SHALL conter as seções: `Visão Geral`, `Diagrama de Arquitetura`, `Decisões de Design`, `Componentes`, `Segurança`, `Escalabilidade` e `Custo Estimado`.
4. WHEN a seção `Diagrama de Arquitetura` é lida, THE Architecture_Doc SHALL apresentar um diagrama com VPC `10.0.0.0/16`, duas subnets públicas distribuídas em zonas de disponibilidade distintas, duas subnets privadas com RDS, Internet Gateway, Route Table pública, SG_EC2, SG_RDS e o fluxo Internet → IGW → EC2 → RDS.
5. WHEN a seção `Decisões de Design` é lida, THE Architecture_Doc SHALL incluir justificativas para EC2 `t3.micro`, RDS PostgreSQL 15, classe `db.t3.micro`, AMI Amazon Linux 2023, topologia com duas subnets públicas e duas privadas e uso do `LabInstanceProfile` via data source.
6. WHEN a seção `Custo Estimado` é lida, THE Architecture_Doc SHALL apresentar valores estimados em USD/mês para EC2, RDS, armazenamento EBS e IPv4 público, além de indicar que o custo de transferência de dados depende do tráfego e das franquias aplicáveis e incluir um link para a AWS Pricing Calculator.
7. WHEN a seção `Segurança` é lida, THE Architecture_Doc SHALL descrever o isolamento de rede do RDS, as regras de Security Group, o gerenciamento de credenciais, o acesso SSH restrito por CIDR e o uso do `LabInstanceProfile`.
8. WHEN a seção `Componentes` menciona o instance profile da EC2, THE Architecture_Doc SHALL referenciar o nome correto `LabInstanceProfile`.

---

### Requisito 3: Conformidade Contínua do Código Terraform

**User Story:** Como estudante, quero que o código Terraform permaneça em conformidade com os padrões de formatação e validação, para evitar alterações que quebrem a infraestrutura.

**Status:** Implementado e validado anteriormente.

#### Critérios de Aceitação

1. THE Sistema SHALL manter os arquivos `.tf` de `terraform/` formatados conforme o padrão HCL, de modo que `terraform fmt -check -recursive` retorne exit code 0.
2. THE Sistema SHALL manter a configuração Terraform válida, de modo que `terraform init` seguido de `terraform validate` retorne exit code 0.
3. WHEN novos arquivos `.tf` são adicionados, THE Sistema SHALL garantir que eles passem por `terraform fmt -check` antes de serem integrados à branch `main`.
4. IF variáveis sensíveis como `ec2_public_key`, `db_password` e `moodle_admin_password` não estiverem definidas, THEN THE Terraform_CLI SHALL solicitar os valores ou retornar erro de variável ausente, sem utilizar valores vazios.
5. THE Terraform_CLI SHALL não planejar a criação de recursos IAM não permitidos pelo AWS Academy Learner Lab, incluindo novas roles, usuários e instance profiles.
6. WHEN `terraform fmt -check` detectar diferenças de formatação, THE Terraform_CLI SHALL retornar exit code diferente de zero.
7. FOR ALL arquivos `.tf`, aplicar `terraform fmt` duas vezes SHALL produzir o mesmo resultado, garantindo idempotência da formatação.

---

### Requisito 4: Configuração dos GitHub Secrets

**User Story:** Como estudante, quero configurar os GitHub Secrets necessários para que o workflow `terraform-plan.yml` execute sem expor credenciais no código.

**Status:** Configurado e validado anteriormente por execução do workflow de Terraform Plan.

#### Critérios de Aceitação

1. THE Repositório SHALL utilizar os seguintes GitHub Secrets, quando necessários: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `TF_VAR_ec2_public_key`, `TF_VAR_ssh_allowed_cidr`, `TF_VAR_db_password` e `TF_VAR_moodle_admin_password`.
2. WHEN o workflow `terraform-plan.yml` é acionado via `workflow_dispatch` com credenciais válidas, THE Workflow SHALL configurar as credenciais AWS sem erro.
3. WHEN o Workflow executa a verificação de identidade AWS, SHALL retornar exit code 0 se as credenciais temporárias forem válidas.
4. WHEN o Workflow executa o Terraform Plan, SHALL fornecer as variáveis sensíveis por meio das variáveis de ambiente `TF_VAR_*`.
5. THE Sistema SHALL não conter credenciais AWS reais rastreadas pelo Git.
6. IF as credenciais temporárias do AWS Academy Learner Lab expirarem, THEN o workflow SHALL indicar falha de autenticação, exigindo a renovação dos secrets.
7. THE Workflow SHALL evitar a exibição de valores de senhas nos logs de execução.

---

### Requisito 5: Manutenção do Pipeline CI/CD

**User Story:** Como estudante, quero manter os workflows de GitHub Actions configurados para validar a infraestrutura e os arquivos do projeto.

**Status:** Workflows implementados; a validação individual de todos os quatro workflows deve ser confirmada.

#### Critérios de Aceitação

1. WHEN um push ou pull request para a branch `main` for criado, THE Workflow `terraform-validate.yml` SHALL executar verificações de formatação e validação do Terraform.
2. WHEN acionado, THE Workflow `docker-lint.yml` SHALL executar a análise estática do Dockerfile com Hadolint.
3. WHEN acionado via `workflow_dispatch` com GitHub Secrets válidos, THE Workflow `terraform-plan.yml` SHALL executar as etapas de inicialização, formatação, validação e planejamento do Terraform.
4. WHEN acionado via `workflow_dispatch` com uma URL válida da EC2, THE Workflow `health-check.yml` SHALL executar `scripts/health-check.sh` e verificar a disponibilidade HTTP do Moodle.
5. IF algum arquivo Terraform não estiver formatado, THEN o workflow de validação SHALL falhar e indicar a etapa problemática.
6. THE Sistema SHALL manter os workflows `terraform-validate.yml`, `terraform-plan.yml`, `docker-lint.yml` e `health-check.yml` em `.github/workflows/`.

---

### Requisito 6: Ambiente Docker Local

**User Story:** Como estudante, quero que o ambiente Docker local do Moodle suba sem erros, para validar a aplicação antes de qualquer implantação na AWS.

**Status:** Ambiente Docker local executado e utilizado anteriormente; não confundir essa validação com um deploy na AWS.

#### Critérios de Aceitação

1. WHEN o comando `docker compose -f docker/docker-compose.yml up -d` é executado na raiz do Repositório com o arquivo `docker/.env` configurado, THE Sistema SHALL inicializar os serviços `db` e `moodle`.
2. WHEN o serviço `moodle` está em execução local, THE Health_Check SHALL verificar a disponibilidade de `http://localhost:8080` e `http://localhost:8080/login/index.php`.
3. THE Sistema SHALL conter `docker/.env.example` com as variáveis necessárias documentadas, incluindo configurações do banco de dados, usuário administrador e nome do site.
4. IF o arquivo `docker/.env` não existir, THEN o ambiente SHALL informar a ausência da configuração necessária, sem utilizar senhas reais hardcoded como fallback.
5. WHEN `docker compose up -d` for executado novamente, THE Sistema SHALL manter o comportamento idempotente esperado do Compose.
6. WHEN `docker compose down` for executado, THE Sistema SHALL parar e remover os contêineres sem remover volumes persistentes, a menos que uma operação específica de remoção de volumes seja solicitada.

---

### Requisito 7: Corretude do Código de Deploy na EC2

**User Story:** Como estudante, quero que o `user_data.sh` e os módulos Terraform estejam corretamente escritos para automatizar o deploy do Moodle na EC2 quando houver uma implantação autorizada.

**Status:** Código estruturalmente implementado; implantação real com `terraform apply` não executada.

#### Critérios de Aceitação

1. THE User_Data SHALL conter os comandos necessários para instalar Docker Engine e Docker Compose v2 via `dnf`, conforme a configuração do Amazon Linux 2023.
2. THE User_Data SHALL clonar o repositório utilizando a URL parametrizada por `templatefile`.
3. THE User_Data SHALL gerar o arquivo `/opt/implement_Moodle/docker/.env` com as variáveis necessárias para conexão ao banco e configuração administrativa do Moodle.
4. THE User_Data SHALL restringir as permissões do arquivo `.env` após sua criação.
5. THE User_Data SHALL executar `docker compose -f docker-compose.aws.yml up -d --build` no diretório de implantação do Moodle.
6. IF o DNS público da EC2 não puder ser obtido via IMDSv2, THEN THE User_Data SHALL registrar erro e interromper a inicialização quando esse dado for obrigatório.
7. WHEN os outputs do Terraform forem produzidos, THE Sistema SHALL disponibilizar os outputs de endereço da aplicação e endpoint do RDS, incluindo `moodle_url` e `rds_endpoint`.
8. THE módulo `compute` SHALL passar ao `templatefile` as variáveis necessárias, incluindo `github_repo_url`, `db_host`, `db_port`, `db_name`, `db_username`, `db_password` e `moodle_admin_password`.

---

### Requisito 8: Segurança e Conformidade com o AWS Academy Learner Lab

**User Story:** Como estudante, quero que a infraestrutura respeite as restrições do AWS Academy Learner Lab e aplique boas práticas de segurança.

**Status:** Estrutura revisada e Terraform Plan validado anteriormente; nenhuma implantação real foi executada.

#### Critérios de Aceitação

1. THE Sistema SHALL referenciar o IAM Instance Profile preexistente por meio de `data "aws_iam_instance_profile"`, utilizando o nome `LabInstanceProfile`, sem declarar novos recursos IAM não permitidos.
2. THE SG_RDS SHALL permitir ingresso TCP na porta 5432 exclusivamente a partir do Security Group da EC2.
3. THE RDS SHALL utilizar `publicly_accessible = false`.
4. WHEN `var.ssh_allowed_cidr` for definido, THE SG_EC2 SHALL restringir o ingresso SSH ao CIDR informado.
5. THE Sistema SHALL marcar variáveis sensíveis, como `db_password`, `moodle_admin_password` e `ec2_public_key`, com `sensitive = true` quando aplicável.
6. THE Sistema SHALL não conter arquivos `.tfvars` com credenciais reais rastreados pelo Git.
7. IF as credenciais temporárias do AWS Academy Learner Lab expirarem, THEN o Terraform SHALL retornar erro de autenticação e não deverá ser considerado que a infraestrutura foi implantada.
8. THE EC2 SHALL utilizar volume raiz criptografado e tipo `gp3`, conforme a configuração do módulo `compute`.

**Observação de segurança:** variáveis marcadas como `sensitive` não garantem que seus valores estejam ausentes do estado Terraform ou de metadados de inicialização da instância. O gerenciamento seguro de segredos deve considerar essas limitações.

---

### Requisito 9: Conformidade Estrutural do Repositório

**User Story:** Como estudante, quero que o repositório mantenha os arquivos esperados pela rubrica de avaliação, para facilitar a correção automatizada e manual.

**Status:** Estrutura implementada; verificação final dos caminhos deve ser realizada antes da entrega.

#### Critérios de Aceitação

1. THE Repositório SHALL conter os arquivos principais de Terraform: `versions.tf`, `main.tf`, `variables.tf`, `terraform.tfvars.example` e os arquivos dos módulos `networking`, `database` e `compute`, incluindo `user_data.sh`.
2. THE Repositório SHALL conter `docker/Dockerfile`, `docker/docker-compose.yml`, `docker/docker-compose.aws.yml` e `docker/.env.example`.
3. THE Repositório SHALL conter `docs/architecture-design.md`.
4. THE Repositório SHALL conter `scripts/health-check.sh`.
5. THE Repositório SHALL conter os quatro workflows em `.github/workflows/`.
6. WHEN `terraform validate` é executado após `terraform init`, THE Terraform_CLI SHALL reconhecer os três módulos locais `./modules/networking`, `./modules/database` e `./modules/compute`.
7. THE arquivo `terraform/terraform.tfvars.example` SHALL documentar as variáveis declaradas em `terraform/variables.tf`, incluindo `github_repo_url`.

---

## Observações sobre validação e implantação

A validação local, os testes automatizados e o Terraform Plan não equivalem à implantação efetiva da infraestrutura na AWS.

A implantação real depende de credenciais temporárias válidas, permissões disponíveis no AWS Academy Learner Lab e autorização para executar `terraform apply`.

O projeto não deve ser considerado implantado na AWS enquanto não houver evidência de execução bem-sucedida dessa etapa.

## Uso de ferramentas de IA

Ferramentas de inteligência artificial podem ser utilizadas como apoio à elaboração, revisão, documentação e validação do projeto. O uso dessas ferramentas deve ser informado na documentação de entrega, identificando as atividades em que houve assistência.
