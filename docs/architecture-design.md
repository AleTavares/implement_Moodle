# Design de Arquitetura

> **Status real desta entrega (leia antes de avaliar):** o Terraform está **implementado e validado estaticamente** (`terraform fmt -check`, `init -backend=false` e `validate` com exit 0). **Não** foi executado `terraform plan`, `apply` nem `destroy`: nenhum recurso foi provisionado na AWS, e não há URL pública do Moodle em nuvem. O Moodle foi validado **localmente** com Docker. Detalhes em [`docs/terraform-implementacao.md`](terraform-implementacao.md) e [`docs/evidencias/README.md`](evidencias/README.md).

---

## Visão Geral

A solução descreve a implantação do Moodle 4.1 na AWS (região `us-east-1`, ambiente AWS Learner Lab) com Terraform. A infraestrutura é composta por uma VPC com duas subnets públicas e duas privadas em duas Zonas de Disponibilidade, um Internet Gateway, uma instância EC2 na subnet pública e uma instância RDS PostgreSQL em subnet privada, protegidas por dois Security Groups.

O Moodle roda em um contêiner Docker na EC2. O `user_data.sh` (injetado por `templatefile()`) instala Docker e Compose, clona este repositório, espera o RDS aceitar conexões na porta 5432, constrói a imagem (`docker build -t moodle-prod:local`), sobe o contêiner com um `docker-compose.prod.yml` gerado no boot (porta 80 do host para 80 do contêiner) e executa a instalação do Moodle por linha de comando (`install.php`) somente se o `config.php` ainda não existir. O contêiner se conecta ao RDS pelo endereço privado do banco, dentro da VPC. O banco não é acessível pela internet.

As decisões de alto nível foram: EC2 `t3.micro` (1 GiB de RAM, com swap de 2 GB para o build da imagem e o Moodle) e RDS `db.t3.micro` (menor classe, custo mínimo), com `gp3` nos dois discos; RDS em subnet privada sem rota de internet; acesso ao RDS somente a partir do Security Group da EC2; SSH restrito a um IP `/32` informado pelo operador; reuso do `LabInstanceProfile` existente por data source, sem criar recursos IAM; senhas como variáveis `sensitive` sem valor padrão; estado do Terraform local.

O ambiente Docker local (Moodle + PostgreSQL 15) foi executado e validado antes da AWS. Ver [`docs/docker-moodle.md`](docker-moodle.md).

## Diagrama de Arquitetura

![Diagrama da arquitetura do Moodle na AWS](img/arquitetura-moodle-aws.png)

O diagrama usa os ícones de arquitetura da AWS e mostra: VPC `10.0.0.0/16`; subnets públicas `10.0.1.0/24` (us-east-1a) e `10.0.2.0/24` (us-east-1b); subnets privadas `10.0.11.0/24` (us-east-1a) e `10.0.12.0/24` (us-east-1b); Internet Gateway; route table pública (`0.0.0.0/0` para o IGW) e privada (somente rota local, sem NAT); EC2 `t3.micro` na subnet pública 1; RDS PostgreSQL 15.19 `db.t3.micro` com o DB subnet group nas duas subnets privadas; `sg-app` (portas 80 e 22) e `sg-db` (porta 5432 com origem em `sg-app`); e o fluxo Internet → IGW → EC2 → RDS.

O Security Group não tem ícone no conjunto usado e aparece como borda tracejada, notação de agrupamento da AWS. A instância RDS fica na subnet privada 1 (us-east-1a); a subnet privada 2 existe porque o DB subnet group exige duas AZs, e não hospeda instância (Multi-AZ desligado).

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo de instância EC2 | `t3.micro` | Conforme orientação do professor para o módulo compute (t3.micro). O template, a rubrica e o docs/architecture.md citam t3.medium; a divergência é assumida e documentada. Risco: 1 GiB de RAM, build do Moodle mais lento. Mitigação: swap de 2 GB no user_data.sh e gp3 de 20 GB. |
| Engine do banco de dados | RDS PostgreSQL 15 (`15.19`) | Mesma família do PostgreSQL 15 usado no ambiente Docker local, e suportado pelo Moodle 4.1. A versão `15.19` foi consultada como disponível na região (evidência `rds-postgres15-versions.png`). |
| Classe da instância RDS | `db.t3.micro` | Menor classe disponível para a engine, custo mínimo e carga suficiente para estudo. Combinação consultada como orderable (evidência `rds-orderable-options.png`). |
| Armazenamento do RDS | 20 GB `gp3`, criptografado | Tamanho mínimo prático. `gp3` foi consultado como suportado (evidência `rds-gp3-storage-limits.png`). A estimativa de custo usa o mesmo `gp3` de 20 GB. |
| AMI da EC2 | Amazon Linux 2023 (kernel 6.1) via data source | AMI atual, com Docker disponível por `dnf`. O data source evita fixar um ID de AMI que muda. O filtro exclui as variantes de kernel 6.12 e 6.18. |
| Topologia de rede | 2 subnets públicas + 2 subnets privadas, em us-east-1a e us-east-1b | EC2 pública para HTTP e SSH. RDS privado por segurança. O DB subnet group exige 2 AZs. **Diverge do template (1 pública + 2 privadas):** a segunda pública reserva a AZ b para uma evolução futura, sem custo adicional. |
| Saída das subnets privadas | Sem NAT Gateway | O RDS não precisa de internet, e o NAT geraria custo contínuo. A route table privada só tem rota local. |
| Acesso IAM na EC2 | `LabInstanceProfile` via data source | O Learner Lab não permite criar roles. O template cita `LabRole`: no Lab, o instance profile que referencia a `LabRole` é o `LabInstanceProfile`, e é ele que o `aws_instance` aceita. Nenhum `aws_iam_*` é criado. |
| Endereço público da EC2 | IP público automático, sem Elastic IP | Elastic IP adicionaria custo e uma dependência. O acesso é pelo DNS público da instância (output `ec2_public_dns`). |
| Key pair | `vockey` (existente no Lab) | Evita gerar e armazenar chave privada no estado do Terraform. |
| Estado do Terraform | Backend local | Escopo do Lab. Consequências em Segurança. |
| Moodle na EC2 | Contêiner Docker construído do `docker/Dockerfile` do repositório | Reaproveita a imagem validada localmente. Docker Compose v2 `v5.7.2` instalado dos releases oficiais com verificação SHA-256. |

## Componentes

Os nomes abaixo vêm do código em `terraform/` (prefixo `moodle-aws`).

### VPC

`aws_vpc.this` no módulo `networking`. CIDR `10.0.0.0/16`, região `us-east-1`, `enable_dns_support = true` e `enable_dns_hostnames = true`. Tag `Name = moodle-aws-vpc`.

### Subnets

| Nome | Tipo | CIDR | AZ | Hospeda |
|---|---|---|---|---|
| `moodle-aws-public-1` | pública (`map_public_ip_on_launch = true`) | `10.0.1.0/24` | us-east-1a | EC2 do Moodle |
| `moodle-aws-public-2` | pública | `10.0.2.0/24` | us-east-1b | nenhum recurso (reserva) |
| `moodle-aws-private-1` | privada | `10.0.11.0/24` | us-east-1a | RDS PostgreSQL |
| `moodle-aws-private-2` | privada | `10.0.12.0/24` | us-east-1b | nenhum recurso (exigida pelo DB subnet group) |

### Internet Gateway e Route Table

- `moodle-aws-igw`: Internet Gateway anexado à VPC.
- `moodle-aws-rt-public`: rota `0.0.0.0/0` para o IGW, associada às duas subnets públicas.
- `moodle-aws-rt-private`: somente a rota local da VPC, sem rota de internet e sem NAT, associada às duas subnets privadas.

### Security Group — EC2

Recurso `moodle-aws-app`, tag `Name = sg-app`. (A AWS rejeita nomes de Security Group que começam com `sg-`, por isso o nome do recurso é `moodle-aws-app` e `sg-app` fica na tag.)

| Sentido | Porta | Origem/destino | Observação |
|---|---|---|---|
| Ingresso | 80/tcp | `0.0.0.0/0` | HTTP público do Moodle |
| Ingresso | 22/tcp | variável `ssh_allowed_cidr` | IP do operador em `/32`. Sem valor padrão, e a validação rejeita `0.0.0.0/0` |
| Egresso | todos | `0.0.0.0/0` | Necessário para baixar pacotes, imagens e o repositório no boot |

### Security Group — RDS

Recurso `moodle-aws-db`, tag `Name = sg-db`. Ingresso somente na porta 5432/tcp, com origem no Security Group da EC2 (`referenced_security_group_id`), sem nenhum CIDR. Nenhuma regra de egresso é declarada; como o Terraform remove a regra de saída padrão da AWS ao criar o Security Group, o RDS fica sem tráfego de saída liberado (comportamento documentado do provider, não verificado na AWS).

### Instância EC2

Módulo `compute`, recurso `aws_instance.moodle` (`moodle-aws-ec2`).

- Tipo `t3.micro` (2 vCPU, 1 GiB de RAM); AMI Amazon Linux 2023 (kernel 6.1, x86_64) resolvida por data source.
- Subnet pública 1 (us-east-1a), `sg-app`, IP público associado.
- Key pair `vockey`; instance profile `LabInstanceProfile` (data source).
- IMDSv2 obrigatório (`http_tokens = required`).
- Volume raiz `gp3`, 20 GB, criptografado.
- `user_data.sh` via `templatefile()`. No boot: swap de 2 GB (necessário, pois a `t3.micro` tem 1 GiB de RAM); instalação de Docker (verificando versão ≥ 24) e Git; Docker Compose `v5.7.2` com SHA-256; clone do repositório em `/opt/moodle`; espera pelo RDS (60 tentativas na porta 5432); `docker build`; subida do contêiner `moodle` na porta 80; `install.php` somente se `config.php` não existir; validação por `curl`.

Esse script **nunca foi executado em uma EC2**. Seu comportamento real no boot é uma suposição até o `apply`.

### RDS PostgreSQL

Módulo `database`. `aws_db_instance` (`moodle-aws-db`): engine `postgres` `15.19`, classe `db.t3.micro`, `gp3`, 20 GB, criptografado, `multi_az = false`, `publicly_accessible = false`, `backup_retention_period = 0`, `skip_final_snapshot = true` (permite o `destroy` no Lab). DB subnet group `moodle-aws-db-subnets` nas duas subnets privadas, e `sg-db` como único Security Group. Banco `moodle` e usuário `moodle` por padrão; a senha vem de `TF_VAR_db_password`.

## Segurança

- **Isolamento de rede:** o RDS fica em subnets privadas, com `publicly_accessible = false` e uma route table sem rota de internet.
- **Menor privilégio nos Security Groups:** o RDS aceita apenas 5432 vindo do `sg-app`. A EC2 expõe somente 80 (público) e 22 (restrito).
- **SSH restrito:** `ssh_allowed_cidr` é obrigatório, sem padrão, em `/32`, e a validação da variável rejeita `0.0.0.0/0`.
- **Credenciais:** `db_password` e `moodle_admin_password` são `sensitive`, sem valor padrão, e entram por `TF_VAR_*`. Não há senha no código nem no `docker-compose.yml`. O `.gitignore` cobre `.env`, `*.tfvars` e estado do Terraform.
- **IAM:** só o `LabInstanceProfile` existente, lido por data source. Não há `aws_iam_*`, Route 53, ACM nem CloudFront.
- **Instância:** IMDSv2 obrigatório; volume raiz e RDS criptografados.

**Riscos aceitos e não mitigados** (limites do Lab e do escopo):

1. As senhas ficam no `terraform.tfstate` local, em texto claro.
2. As senhas são enviadas no `user_data`, que fica legível pelos metadados da instância e nos logs do cloud-init, embora sejam passadas em base64 e o script grave o arquivo de ambiente com permissão `0600`.
3. As senhas chegam ao contêiner como variáveis de ambiente.
4. Durante o `install.php`, argumentos de linha de comando podem aparecer na lista de processos.
5. O acesso é por **HTTP sem TLS** (sem ACM/Route 53 no Lab). Credenciais de login do Moodle trafegam sem criptografia.
6. O estado é local, sem bloqueio nem backup.
7. Porta 80 aberta para `0.0.0.0/0` por exigência do desafio.

Em produção seriam necessários um gerenciador de segredos, TLS e backend remoto.

## Escalabilidade

**Limitações atuais:** uma única EC2 `t3.micro` em uma única AZ, sem balanceador e sem alta disponibilidade. A memória de 1 GiB é a principal limitação: o build da imagem e a instalação do Moodle dependem do swap de 2 GB e ficam mais lentos, e a instância suporta pouca carga simultânea. RDS `db.t3.micro` Single-AZ, sem backups automáticos (`backup_retention_period = 0`). Os arquivos do Moodle (`moodledata`) ficam em volume Docker local da EC2, portanto a aplicação não escala horizontalmente sem alterar essa camada.

**Evolução para produção** (não implementada):

- Aumentar a memória da EC2 trocando `instance_type` no módulo `compute` para `t3.small` (2 GiB) ou `t3.medium` (4 GiB), o que dispensa o swap como requisito e acelera o build.
- Application Load Balancer nas duas subnets públicas, com TLS (ACM, fora do Lab).
- Auto Scaling Group com launch template no lugar da instância única, e `moodledata` em armazenamento compartilhado (por exemplo EFS) e sessões/cache em Redis.
- RDS com `multi_az = true`, retenção de backup maior e `skip_final_snapshot = false`.
- NAT Gateway se as instâncias passarem a ficar em subnets privadas.
- Backend remoto do Terraform (S3 com bloqueio).

**Mudanças no Terraform:** adicionar módulos para ALB e Auto Scaling; trocar `aws_instance` por `aws_launch_template` e `aws_autoscaling_group`; alterar `multi_az`, `backup_retention_period` e `skip_final_snapshot` no módulo `database`; usar a segunda subnet pública (já existente) para o ALB; configurar backend remoto em `versions.tf`/`main.tf`.

## Custo Estimado

Estimativa feita na AWS Pricing Calculator, região `us-east-1`, On-Demand, uso contínuo de 730 horas/mês. Os valores abaixo vêm da calculadora. EC2 e RDS já incluem o armazenamento (EBS gp3 de 20 GB da EC2 e gp3 de 20 GB do RDS).

**Link da estimativa:** <https://calculator.aws/#/estimate?id=c46affcccbe4239d2ca172a8d3e1d98ed7676990>

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.micro`, On-Demand, 730h, com EBS gp3 de 20 GB | 9,19 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730h, com armazenamento gp3 de 20 GB | 15,44 |
| IPv4 público (VPC) | 1 endereço, 730h | 3,65 |
| Transferência de dados | 10 GB/mês | 0,50 |
| **Total estimado** | | **28,78** |

- Custo inicial (upfront): US$ 0,00.
- Total de 12 meses: US$ 345,36.

A configuração da estimativa (EC2 `t3.micro`, RDS `db.t3.micro` com `gp3`) corresponde ao Terraform implementado. No Learner Lab o consumo é debitado dos créditos do laboratório, e a estimativa não foi comparada com uma fatura real, pois nada foi provisionado.

> Referência: [AWS Pricing Calculator](https://calculator.aws/)
