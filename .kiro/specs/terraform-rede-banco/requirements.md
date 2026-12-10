# Requirements Document

## Introduction

Esta spec cobre a criação da infraestrutura Terraform para rede (módulo `networking`) e banco de dados (módulo `database`) do projeto Moodle Docker AWS Challenge, além dos arquivos raiz do projeto Terraform e um stub do módulo `compute`. O objetivo é provisionar, via Terraform, a VPC, subnets, security groups, Internet Gateway e instância RDS PostgreSQL 15 no AWS Learn Lab (`us-east-1`), seguindo as restrições de permissão do ambiente educacional e as boas práticas de segurança definidas em `docs/security-practices.md`.

A entrega deve passar em `terraform fmt -check -recursive`, `terraform validate` e `pytest tests/` sem quebrar nenhum teste existente.

---

## Glossary

- **Terraform_Root**: conjunto de arquivos `versions.tf`, `main.tf`, `variables.tf`, `outputs.tf` e `terraform.tfvars.example` localizados em `terraform/`.
- **Módulo_Networking**: módulo Terraform em `terraform/modules/networking/` responsável pela VPC, subnets, Internet Gateway, route table e security groups.
- **Módulo_Database**: módulo Terraform em `terraform/modules/database/` responsável pelo RDS PostgreSQL 15 e pelo subnet group.
- **Módulo_Compute**: módulo Terraform em `terraform/modules/compute/` que nesta spec contém apenas um stub indicando implementação futura.
- **Gitignore**: arquivo `.gitignore` na raiz do repositório que define os padrões de arquivos não versionados.
- **SG_EC2**: security group da instância EC2 criado pelo Módulo_Networking.
- **SG_RDS**: security group do RDS criado pelo Módulo_Networking.
- **VPC**: Virtual Private Cloud AWS com CIDR `10.0.0.0/16`.
- **Subnet_Pública**: subnet `10.0.1.0/24` em `us-east-1a` com atribuição automática de IP público.
- **Subnet_Privada_AZ_A**: subnet `10.0.2.0/24` em `us-east-1a`, sem rota para Internet Gateway.
- **Subnet_Privada_AZ_B**: subnet `10.0.3.0/24` em `us-east-1b`, sem rota para Internet Gateway.
- **IGW**: Internet Gateway associado à VPC.
- **Route_Table_Pública**: route table com rota `0.0.0.0/0 → IGW`, associada à Subnet_Pública.
- **RDS**: instância `aws_db_instance` PostgreSQL 15 `db.t3.micro` localizada nas subnets privadas.
- **Subnet_Group_RDS**: `aws_db_subnet_group` cobrindo Subnet_Privada_AZ_A e Subnet_Privada_AZ_B.
- **Variável_Sensível**: variável Terraform com `sensitive = true` e sem `default`, fornecida exclusivamente via `terraform.tfvars` (não versionado).

---

## Requirements

### Requisito 1 — Padrões do .gitignore para Terraform

**User Story:** Como aluno, quero que o repositório impeça o versionamento acidental de arquivos sensíveis e temporários do Terraform, para que nenhuma credencial ou estado local seja exposto no histórico do Git.

#### Critérios de Aceitação

1. THE Gitignore SHALL conter a entrada `.terraform/` para excluir o diretório de plugins e providers baixados por `terraform init`.
2. THE Gitignore SHALL conter as entradas `*.tfstate` e `*.tfstate.*` para excluir todos os arquivos de estado do Terraform.
3. THE Gitignore SHALL conter as entradas `tfplan` e `*.tfplan` para excluir arquivos de plano gerados por `terraform plan -out`.
4. THE Gitignore SHALL conter a entrada `crash.log` para excluir o log de pânico do Terraform.
5. THE Gitignore SHALL **não** conter a entrada `.terraform.lock.hcl`, garantindo que esse arquivo seja versionado para reprodutibilidade do provider.
6. WHEN `git check-ignore -v` for executado contra um arquivo com padrão `terraform.tfstate` presente no repositório, THE Gitignore SHALL produzir saída indicando a regra correspondente e código de saída 0.
7. WHEN `git check-ignore -v` for executado contra um arquivo com padrão `*.tfplan` presente no repositório, THE Gitignore SHALL produzir saída indicando a regra correspondente e código de saída 0.
8. IF o repositório contiver o arquivo `terraform.tfvars`, THEN THE Gitignore SHALL fazer o Git retornar código de saída 0 para esse arquivo, excluindo-o do versionamento.

---

### Requisito 2 — Arquivo `terraform/versions.tf`

**User Story:** Como desenvolvedor, quero um arquivo `versions.tf` que declare o provider AWS e a versão mínima do Terraform, para que o ambiente de CI e qualquer colaborador usem versões compatíveis.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL conter o arquivo `terraform/versions.tf` com um bloco `terraform {}` declarando `required_version = "~> 1.9"` (compatível com a versão 1.9.x instalada no ambiente de referência do projeto).
2. THE Terraform_Root SHALL declarar no bloco `required_providers` o provider `hashicorp/aws` com restrição de versão `~> 5.0`.
3. THE Terraform_Root SHALL configurar o bloco `provider "aws"` com `default_tags { tags = { Project = var.project_name } }` para aplicar a tag `Project` a todos os recursos AWS criados pelo provider.
4. THE Terraform_Root SHALL **não** conter comentário `# TODO:` em `versions.tf`, pois esse arquivo é o único `.tf` explicitamente excluído da exigência de TODO pelos testes do template.

---

### Requisito 3 — Arquivo `terraform/main.tf`

**User Story:** Como desenvolvedor, quero um `main.tf` raiz que instancie os módulos `networking`, `database` e o stub `compute`, para que `terraform validate` reconheça a estrutura completa e passe sem erros.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL conter o arquivo `terraform/main.tf` com um bloco `module "networking"` apontando para `./modules/networking` e passando explicitamente os argumentos: `project_name`, `aws_region`, `ssh_allowed_cidr`.
2. THE Terraform_Root SHALL conter no mesmo arquivo um bloco `module "database"` apontando para `./modules/database` e passando explicitamente os argumentos: `project_name`, `db_username`, `db_password`, `db_name`, `private_subnet_ids = module.networking.private_subnet_ids`, `rds_security_group_id = module.networking.rds_security_group_id`.
3. THE Terraform_Root SHALL conter um bloco `module "compute"` apontando para `./modules/compute` passando ao menos os argumentos `project_name` e `aws_region`, de modo que o validate não produza erro de variável indefinida no stub.
4. THE Terraform_Root SHALL conter ao menos um comentário `# TODO:` em `main.tf`; o comentário pode indicar, por exemplo, adição de backend remoto S3 ou configuração de múltiplas regiões em produção.
5. WHEN `terraform init` seguido de `terraform validate` for executado no diretório `terraform/`, THE Terraform_Root SHALL encerrar com código de saída 0 e exibir a mensagem "Success! The configuration is valid."

---

### Requisito 4 — Arquivo `terraform/variables.tf`

**User Story:** Como desenvolvedor, quero um `variables.tf` raiz com todas as variáveis obrigatórias do projeto, para que nenhuma entrada fique sem declaração e o `terraform validate` passe.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL declarar as variáveis `aws_region`, `project_name`, `ec2_instance_type`, `ssh_allowed_cidr` e `db_name` com tipo `string`, um atributo `description` não vazio; `aws_region` terá `default = "us-east-1"` e `ec2_instance_type` terá `default = "t3.medium"`; `project_name`, `ssh_allowed_cidr` e `db_name` não terão atributo `default`.
2. THE Terraform_Root SHALL declarar as variáveis `db_username`, `db_password`, `ec2_public_key` e `moodle_admin_password` com tipo `string`, `sensitive = true`, sem atributo `default` e com atributo `description` não vazio.
3. THE Terraform_Root SHALL conter a variável `ec2_public_key` com `description` contendo a expressão "formato OpenSSH" ou "OpenSSH format", de modo que a string apareça literalmente no arquivo.
4. THE Terraform_Root SHALL conter ao menos um comentário cuja linha comece por `# TODO:` seguido de texto descrevendo uma melhoria futura; o comentário não deve indicar nenhum recurso real como pendente.
5. WHEN `terraform validate` for executado no diretório raiz do módulo Terraform, THE Terraform_Root SHALL encerrar com código de saída 0 e não exibir nenhuma mensagem contendo a palavra "error".
6. IF uma variável obrigatória listada nos critérios 1 ou 2 estiver ausente do arquivo `terraform/variables.tf`, THEN THE Terraform_Root SHALL fazer `terraform validate` encerrar com código de saída diferente de 0 e exibir mensagem indicando a variável não declarada.

---

### Requisito 5 — Arquivo `terraform/outputs.tf`

**User Story:** Como desenvolvedor, quero que os outputs raiz exponham `vpc_id` e `rds_endpoint`, para que esses valores sejam facilmente recuperados após `terraform apply` sem precisar inspecionar o estado manualmente.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL declarar o output `vpc_id` com valor `module.networking.vpc_id`, `description` não vazia e `sensitive = false`.
2. THE Terraform_Root SHALL declarar o output `rds_endpoint` com valor `module.database.rds_endpoint`, `description` não vazia e `sensitive = false`.
3. THE Terraform_Root SHALL declarar exatamente esses dois outputs em `outputs.tf` — nenhum output adicional, em particular nenhum output `ec2_public_dns`.
4. THE Terraform_Root SHALL conter ao menos um comentário `# TODO:` em `outputs.tf` indicando explicitamente que o output `ec2_public_dns` (referenciando `module.compute.ec2_public_dns`) será adicionado na spec do módulo compute.

---

### Requisito 6 — Arquivo `terraform/terraform.tfvars.example`

**User Story:** Como aluno, quero um arquivo de exemplo que liste todas as variáveis com placeholders, para que eu saiba quais valores preencher no meu `terraform.tfvars` local sem expor dados reais no repositório.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL conter o arquivo `terraform/terraform.tfvars.example` listando as variáveis `aws_region`, `project_name`, `ec2_instance_type`, `ec2_public_key`, `ssh_allowed_cidr`, `db_username`, `db_password`, `db_name` e `moodle_admin_password` com valores no formato `"<DESCRIÇÃO>"` (ex.: `"<sua-chave-publica-openssh>"`) sem nenhum valor real.
2. THE Terraform_Root SHALL incluir ao menos um comentário `# TODO:` imediatamente acima de cada variável sensível (`ec2_public_key`, `db_username`, `db_password`, `moodle_admin_password`), orientando o aluno a preencher o valor antes de executar `terraform apply`.
3. THE Gitignore SHALL conter a entrada `terraform.tfvars` de forma que `git status` não liste esse arquivo como rastreado, garantindo que apenas `terraform.tfvars.example` seja versionado.
4. IF o aluno copiar `terraform.tfvars.example` para `terraform.tfvars` sem alterar os placeholders, THEN `terraform apply` SHALL falhar com erro de variável sem `default`, pois as variáveis sensíveis não possuem valor padrão em `variables.tf`.

---

### Requisito 7 — Módulo `networking`: VPC e subnets

**User Story:** Como arquiteto de infraestrutura, quero uma VPC com subnets pública e privadas corretamente configuradas, para que a EC2 tenha acesso à Internet e o RDS fique isolado na rede privada.

#### Critérios de Aceitação

1. THE Módulo_Networking SHALL criar um recurso `aws_vpc` com `cidr_block = "10.0.0.0/16"` e `enable_dns_hostnames = true`.
2. THE Módulo_Networking SHALL criar a Subnet_Pública com `cidr_block = "10.0.1.0/24"`, `availability_zone = "us-east-1a"` e `map_public_ip_on_launch = true`.
3. THE Módulo_Networking SHALL criar a Subnet_Privada_AZ_A com `cidr_block = "10.0.2.0/24"` e `availability_zone = "us-east-1a"`.
4. THE Módulo_Networking SHALL criar a Subnet_Privada_AZ_B com `cidr_block = "10.0.3.0/24"` e `availability_zone = "us-east-1b"`.
5. THE Módulo_Networking SHALL criar um recurso `aws_internet_gateway` com `vpc_id` referenciando o ID do `aws_vpc` criado no critério 1.
6. THE Módulo_Networking SHALL criar um recurso `aws_route_table` com rota `cidr_block = "0.0.0.0/0"` apontando para o IGW e um recurso `aws_route_table_association` vinculando essa route table à Subnet_Pública.
7. THE Módulo_Networking SHALL conter ao menos um comentário `# TODO:` em cada arquivo `.tf` do módulo indicando melhorias futuras (ex.: habilitar VPC Flow Logs em produção).

---

### Requisito 8 — Módulo `networking`: security groups

**User Story:** Como arquiteto de segurança, quero security groups com regras de menor privilégio, para que apenas o tráfego necessário alcance cada recurso.

#### Critérios de Aceitação

1. WHEN o Módulo_Networking for invocado, THE Módulo_Networking SHALL criar o SG_EC2 com uma regra de ingress TCP na porta 80 com origem `0.0.0.0/0`.
2. WHEN o Módulo_Networking for invocado, THE Módulo_Networking SHALL criar no SG_EC2 uma regra de ingress TCP na porta 22 com origem igual ao valor de `var.ssh_allowed_cidr`.
3. WHEN o Módulo_Networking for invocado, THE Módulo_Networking SHALL criar no SG_EC2 uma regra de egress com protocolo `-1` (todos), porta `0` a `0` e destino `0.0.0.0/0`.
4. WHEN o Módulo_Networking for invocado, THE Módulo_Networking SHALL criar o SG_RDS com uma regra de ingress TCP na porta 5432 cuja origem seja o ID do SG_EC2 declarado no atributo `security_groups = [aws_security_group.ec2.id]` do bloco `ingress`, sem nenhum `cidr_blocks` declarado nessa regra.
5. IF a regra de ingress TCP na porta 5432 do SG_RDS contiver o atributo `cidr_blocks` com valor não vazio, THEN THE Módulo_Networking SHALL produzir erro de validação antes da fase de apply, impedindo a criação da infraestrutura.
6. WHEN o Módulo_Networking for invocado, THE Módulo_Networking SHALL exportar os outputs `vpc_id`, `public_subnet_id`, `private_subnet_ids` (lista com exatamente dois IDs, um por subnet privada), `ec2_security_group_id` e `rds_security_group_id`.
7. IF o valor de `var.ssh_allowed_cidr` não for uma string no formato CIDR IPv4 válido (notação `x.x.x.x/n`, onde `n` está entre 0 e 32), THEN THE Módulo_Networking SHALL produzir erro de validação antes da fase de apply.

---

### Requisito 9 — Módulo `database`: RDS PostgreSQL

**User Story:** Como desenvolvedor, quero um RDS PostgreSQL 15 provisionado nas subnets privadas com acesso restrito, para que o Moodle possa conectar ao banco sem expô-lo à Internet.

#### Critérios de Aceitação

1. THE Módulo_Database SHALL criar um recurso `aws_db_subnet_group` referenciando as IDs de Subnet_Privada_AZ_A e Subnet_Privada_AZ_B, recebidas como variáveis do módulo.
2. THE Módulo_Database SHALL criar um recurso `aws_db_instance` com `engine = "postgres"`, `engine_version = "15"`, `instance_class = "db.t3.micro"` e `identifier` derivado de `var.project_name`.
3. THE Módulo_Database SHALL configurar a instância RDS com `allocated_storage = 20` (GB), `storage_type = "gp2"` e `publicly_accessible = false`.
4. THE Módulo_Database SHALL configurar `multi_az = false` e `skip_final_snapshot = true`.
5. THE Módulo_Database SHALL associar a instância RDS ao `aws_db_subnet_group` criado no critério 1 e ao SG_RDS via `vpc_security_group_ids`, recebido como variável do módulo.
6. THE Módulo_Database SHALL receber `db_username`, `db_password` e `db_name` como variáveis com `sensitive = true` e sem valor `default`, repassadas pelo Terraform_Root.
7. THE Módulo_Database SHALL exportar o output `rds_endpoint` com o valor de `aws_db_instance.address` (atributo sem porta) e o output `rds_port` com o valor de `aws_db_instance.moodle.port`.
8. IF o arquivo `variables.tf` do Módulo_Database não declarar `db_name` como variável de entrada, THEN o `terraform validate` SHALL retornar erro de referência indefinida.
9. THE Módulo_Database SHALL conter ao menos um comentário `# TODO:` em cada um dos três arquivos `.tf` do módulo (`main.tf`, `variables.tf`, `outputs.tf`), indicando melhoria futura sem deixar nenhum recurso real pendente.

---

### Requisito 10 — Módulo `compute`: stub

**User Story:** Como desenvolvedor, quero que o módulo `compute` exista com os arquivos obrigatórios mesmo antes de ser implementado, para que os testes do template passem e o `terraform validate` não falhe por módulo inexistente.

#### Critérios de Aceitação

1. THE Módulo_Compute SHALL conter os arquivos `main.tf`, `variables.tf` e `outputs.tf` no diretório `terraform/modules/compute/`.
2. THE Módulo_Compute SHALL conter ao menos um comentário `# TODO:` em cada um desses arquivos indicando que a implementação completa será realizada na spec `terraform-compute`.
3. THE Módulo_Compute SHALL declarar em `variables.tf` ao menos as variáveis `project_name` (string) e `aws_region` (string), que são os argumentos mínimos passados pelo bloco `module "compute"` em `terraform/main.tf`.
4. THE Módulo_Compute SHALL declarar em `outputs.tf` os outputs `ec2_public_dns` e `ec2_instance_id` com `value = null` e tipo explícito `type = string`, para que referências futuras do Terraform_Root não causem erro de validação.
5. WHEN `terraform validate` for executado no diretório `terraform/`, THE Módulo_Compute SHALL não produzir erros de módulo não encontrado ou variável não declarada.

---

### Requisito 11 — Restrições do AWS Learn Lab

**User Story:** Como aluno usando o AWS Learn Lab, quero que nenhum recurso IAM proibido seja declarado no código Terraform, para que `terraform apply` não falhe com `AccessDenied`.

#### Critérios de Aceitação

1. THE Terraform_Root SHALL não conter nenhum bloco `resource` dos tipos `aws_iam_role`, `aws_iam_user`, `aws_iam_instance_profile`, `aws_iam_role_policy`, `aws_route53_*`, `aws_acm_*` ou `aws_cloudfront_*` em qualquer arquivo `.tf` do projeto, incluindo todos os módulos em `terraform/modules/`.
2. THE Terraform_Root SHALL utilizar `"us-east-1"` como valor padrão da variável `aws_region`.
3. WHEN o bloco `provider "aws"` for configurado, THE Terraform_Root SHALL referenciar `var.aws_region` em vez de um valor literal de região.
4. THE Módulo_Networking SHALL declarar a subnet pública com `availability_zone = "us-east-1a"` e as duas subnets privadas com `availability_zone` igual a `"us-east-1a"` e `"us-east-1b"` respectivamente.
5. IF o projeto requer associação de perfil IAM à instância EC2, THEN THE Módulo_Compute SHALL utilizar exclusivamente um bloco `data "aws_iam_instance_profile"` para referenciar o perfil existente, sem declarar nenhum bloco `resource` de tipo IAM.

---

### Requisito 12 — Conformidade com testes do template

**User Story:** Como desenvolvedor, quero que todos os arquivos Terraform criados atendam às verificações automáticas do `pytest tests/`, para que o CI permaneça verde após a entrega desta spec.

#### Critérios de Aceitação

1. WHEN `pytest tests/` for executado, THE Módulo_Networking, THE Módulo_Database e THE Módulo_Compute SHALL cada um conter exatamente os arquivos `main.tf`, `variables.tf` e `outputs.tf` no seu diretório.
2. WHEN `pytest tests/` for executado, todo arquivo `.tf` nos diretórios `terraform/` e `terraform/modules/` (exceto `terraform/versions.tf`) SHALL conter ao menos uma linha que comece por `# TODO:` seguida de texto.
3. WHEN `pytest tests/` for executado, THE Gitignore SHALL conter literalmente as linhas `.terraform/`, `*.tfstate`, `*.tfstate.*`, `tfplan`, `*.tfplan` e `crash.log`, para que os testes de padrões do gitignore não falhem.
4. WHEN `terraform fmt -check -recursive` for executado no diretório `terraform/`, THE Terraform_Root SHALL retornar código de saída 0 (sem arquivos com formatação incorreta).
