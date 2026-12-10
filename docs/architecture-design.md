# Design de Arquitetura — Moodle Docker AWS Challenge

> Documento preenchido a partir de `docs/architecture-design-template.md`,
> descrevendo a infraestrutura efetivamente implementada em `terraform/`.

## Visão Geral

A solução provisiona, via Terraform na região `us-east-1` do AWS Learn Lab, uma VPC `10.0.0.0/16` com uma subnet pública e duas subnets privadas em AZs distintas. Na subnet pública roda uma instância EC2 `t3.medium` (Amazon Linux 2023) que executa o Moodle 4.1 em contêiner Docker, construído a partir do mesmo `docker/Dockerfile` usado no ambiente local. O banco de dados é uma instância RDS PostgreSQL 15 (`db.t3.micro`, 20 GB) alocada em uma das subnets privadas — a AZ não é fixada pelo código —, sem IP público e sem Multi-AZ.

O Moodle na EC2 conecta-se ao RDS pela rede interna da VPC, na porta 5432. O acesso externo ocorre por HTTP na porta 80, através do Internet Gateway e da route table pública, usando o DNS público atribuído automaticamente à instância. Não há HTTPS: os serviços ACM e CloudFront não estão disponíveis no Learn Lab, e essa limitação é assumida explicitamente neste desenho.

Toda a infraestrutura é declarada em três módulos Terraform (`networking`, `database`, `compute`) orquestrados por um módulo raiz. O script de inicialização (`user_data.sh`) é renderizado com `templatefile()` e instala o Docker, clona o repositório, aguarda a disponibilidade TCP do RDS, constrói a imagem e inicia o Moodle com verificação de saúde HTTP. As credenciais são fornecidas por variáveis sensíveis, nunca versionadas.

## Diagrama de Arquitetura

```mermaid
graph TD
    INTERNET["Internet (HTTP :80)"]

    subgraph VPC["VPC — 10.0.0.0/16 (us-east-1)"]
        IGW["Internet Gateway"]
        RT["Route Table pública\n0.0.0.0/0 → IGW"]

        subgraph PUB["Subnet pública — 10.0.1.0/24 (us-east-1a)"]
            SGEC2["SG EC2\nIngress: TCP 80 (0.0.0.0/0)\nIngress: TCP 22 (ssh_allowed_cidr)\nEgress: irrestrito"]
            EC2["EC2 t3.medium\nAmazon Linux 2023\nDocker + Moodle 4.1\nPorta 80"]
        end

        subgraph PRA["Subnet privada A — 10.0.2.0/24 (us-east-1a)"]
            PRANOTE["Membro do DB Subnet Group"]
        end

        subgraph PRB["Subnet privada B — 10.0.3.0/24 (us-east-1b)"]
            PRBNOTE["Membro do DB Subnet Group"]
        end

        SGRDS["SG RDS\nIngress: TCP 5432\norigem: SG EC2\nEgress: irrestrito"]
        RDS["RDS PostgreSQL 15\ndb.t3.micro, 20 GB\npublicly_accessible = false\nSingle-AZ — AZ definida\nna criação (não fixada)"]
        DBSG["aws_db_subnet_group\nabrange as AZs us-east-1a e us-east-1b"]
    end

    IAM["Instance Profile LabInstanceProfile\n(associa a role LabRole)\nvia data source — nenhum IAM criado"]

    INTERNET -->|":80"| IGW
    IGW --> RT
    RT --> EC2
    EC2 -->|":5432"| RDS
    RDS -.->|"protegido pelo"| SGRDS
    RDS -.->|"alocada em uma subnet do"| DBSG
    DBSG -.->|"referencia"| PRA
    DBSG -.->|"referencia"| PRB
    EC2 -.->|"assume"| IAM
```

O `aws_db_subnet_group` é um recurso lógico que referencia as duas subnets privadas (exigência de ao menos duas AZs da AWS para o grupo). A instância RDS é Single-AZ e é alocada em uma única subnet privada no momento da criação — o código não fixa `availability_zone`, portanto a AZ é escolhida pelo próprio RDS entre as duas disponíveis no grupo; a subnet privada da AZ não utilizada permanece sem recurso de banco ativo. O fluxo de acesso é: Internet → IGW → Route Table pública → EC2 (porta 80) → RDS (porta 5432, rede interna). O RDS não é alcançável diretamente pela Internet.

## Decisões de Design

| Componente | Escolha | Justificativa |
|---|---|---|
| Tipo da instância EC2 | `t3.medium` | 2 vCPUs e 4 GB de RAM suficientes para o Moodle em carga educacional; tipo burstável disponível no Learn Lab com custo compatível com o orçamento do laboratório. |
| Engine do banco | RDS PostgreSQL 15 | Compatível com o ambiente Docker local (`postgres:15`), garantindo paridade entre validação local e nuvem. |
| Classe da instância RDS | `db.t3.micro` | Classe de baixo custo adequada ao cenário educacional; suficiente para os testes e para minimizar o consumo dos créditos do Learn Lab. |
| AMI da EC2 | Amazon Linux 2023 via `data "aws_ami"` | AMI mantida pela AWS, com suporte a `dnf` e ao repositório oficial Docker CE; a resolução dinâmica (filtro `al2023-ami-*-x86_64`, `most_recent`) evita fixar IDs que ficam obsoletos. |
| Topologia de rede | 1 subnet pública + 2 privadas (AZs distintas) | EC2 pública para HTTP/SSH; RDS em subnet privada (AZ escolhida na criação, não fixada) por segurança; as duas AZs privadas atendem à exigência do `aws_db_subnet_group`. As subnets privadas não têm rota para o IGW. |
| Acesso IAM na EC2 | Data source do instance profile preexistente `LabInstanceProfile` (role `LabRole`) | O Learn Lab não permite criar roles, policies ou instance profiles; o perfil pré-provisionado é apenas consultado, sem nenhum recurso IAM criado. |
| Imagem do Moodle | Imagem própria construída a partir de `docker/Dockerfile` (base `php:8.1-apache`) | Mesma imagem Moodle construída nos ambientes local e AWS; instalação headless via `admin/cli/install.php` do Moodle 4.1, orquestrada por `docker/install-moodle.sh`. A solução utiliza uma imagem própria para o Moodle, construída sobre a imagem-base oficial `php:8.1-apache`, em vez de depender de uma imagem pronta do Moodle. |
| Acesso externo | HTTP na porta 80, DNS público da EC2 | ACM e Route 53 não estão disponíveis no Learn Lab; o DNS automático `ec2-...compute-1.amazonaws.com` atende o desafio. |
| Sem NAT Gateway | Subnets privadas sem saída para a Internet | O RDS apenas recebe conexões; prescinde de egress, e o NAT oneraria o crédito do laboratório. |
| Sem Elastic IP | IP público atribuído no launch da subnet pública | O IP muda em stop/start, o que é aceitável no contexto educacional; evita custos adicionais. |
| Backend do Terraform | State local (padrão) | Simplicidade no Learn Lab; o `terraform.tfstate` é ignorado pelo Git e nunca versionado. |
| `skip_final_snapshot = true` no RDS | Sem snapshot final no destroy | Simplifica a limpeza entre sessões do laboratório; em produção a retenção do snapshot final deve ser avaliada. |

## Componentes

### VPC

VPC com CIDR `10.0.0.0/16` na região `us-east-1`, com `enable_dns_support = true` e `enable_dns_hostnames = true` (necessário para o DNS público da EC2 e a resolução do endpoint RDS).

### Subnets

| Nome | Tipo | CIDR | AZ | Papel |
|---|---|---|---|---|
| `moodle-challenge-subnet-public` | Pública (`map_public_ip_on_launch = true`) | `10.0.1.0/24` | `us-east-1a` | Hospeda a EC2 (t3.medium) |
| `moodle-challenge-subnet-private-a` | Privada | `10.0.2.0/24` | `us-east-1a` | Membro do DB Subnet Group — AZ candidata à alocação do RDS |
| `moodle-challenge-subnet-private-b` | Privada | `10.0.3.0/24` | `us-east-1b` | Membro do DB Subnet Group — AZ candidata à alocação do RDS |

O RDS Single-AZ é alocado em uma das duas subnets privadas na criação da instância; o código não fixa a AZ. As subnets privadas não estão associadas a nenhuma route table com rota para a Internet; herdam apenas a rota local da VPC.

### Internet Gateway e Route Table

O Internet Gateway está anexado à VPC. A route table pública contém a rota `0.0.0.0/0 → IGW` e está associada somente à subnet pública. Nenhuma subnet privada possui rota de saída para a Internet.

### Security Group — EC2

| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingress | TCP | 80 | `0.0.0.0/0` (Moodle público) |
| Ingress | TCP | 22 | `var.ssh_allowed_cidr` (default `0.0.0.0/0`, restrição ao IP próprio `/32` recomendada) |
| Egress | Todos | Todas | `0.0.0.0/0` |

O egress aberto é necessário para o `user_data.sh` (instalação de pacotes, clone do repositório e pull da imagem base).

### Security Group — RDS

| Direção | Protocolo | Porta | Origem |
|---|---|---|---|
| Ingress | TCP | 5432 | Apenas o Security Group da EC2 (via `security_groups`, sem `cidr_blocks`) |
| Egress | Todos | Todas | `0.0.0.0/0` |

A porta 5432 aceita conexões exclusivamente de instâncias associadas ao SG da EC2. Não há nenhuma regra com CIDR aberto para o banco.

### Instância EC2

Instância `t3.medium`, AMI Amazon Linux 2023 (resolvida por data source), alocada na subnet pública com IP público no launch. Usa o key pair criado a partir da variável `ec2_public_key` (chave pública SSH, não sensível) e o instance profile `LabInstanceProfile` consultado por data source (role `LabRole`), sem criação de recursos IAM. O `user_data.sh` renderizado por `templatefile()` executa na inicialização: instala o Docker CE (repositório oficial, verificação de versão), o Compose v2, `git` e `netcat`; clona o repositório em `/opt/moodle`; aguarda a conectividade TCP do RDS (30 tentativas, 10 s); constrói a imagem com `docker compose -f docker/docker-compose.aws.yml build`; cria o arquivo de ambiente `.env.aws` com os dados de conexão; inicia o contêiner e faz health check HTTP (60 tentativas, 10 s). A URL pública do Moodle (`MOODLE_URL`) é obtida no boot via metadata service da instância, com token IMDSv2: o script faz `PUT` em `latest/api/token` (TTL de 21600 s) e apresenta o token no header `X-aws-ec2-metadata-token` ao consultar `public-hostname`.

### RDS PostgreSQL

Instância `db.t3.micro`, engine PostgreSQL 15, 20 GB alocados, Single-AZ, `publicly_accessible = false` (sem IP público), `skip_final_snapshot = true`. Alocada em uma subnet privada do `aws_db_subnet_group`, que abrange as subnets privadas das AZs `us-east-1a` e `us-east-1b` — a AZ da instância é definida pelo RDS na criação, não fixada no código. Acesso controlado pelo SG do RDS (porta 5432, origem restrita ao SG da EC2). Os outputs do módulo raiz exportam `ec2_public_dns`, `rds_endpoint` e `vpc_id`.

## Segurança

**Isolamento de rede (defesa em profundidade).** O RDS é inalcançável pela Internet por quatro camadas independentes: subnet privada sem rota para o IGW; `publicly_accessible = false` (sem IP público); DB Subnet Group restrito às subnets privadas; SG com ingress 5432 originado exclusivamente no SG da EC2. O tráfego HTTP (porta 80) é a única exposição deliberada e atende o Moodle.

**Princípio do menor privilégio.** O SSH é limitado por `ssh_allowed_cidr` — o default `0.0.0.0/0` está documentado como inseguro e a descrição da variável orienta restringir ao IP público do aluno em `/32`. Nenhum recurso IAM é criado; o perfil `LabInstanceProfile` (role `LabRole`) é apenas consultado por data source.

**Gerenciamento de credenciais.** As senhas do RDS e do administrador Moodle são variáveis Terraform `sensitive = true` sem valor default, fornecidas via `terraform.tfvars` (ignorado pelo Git) ou `TF_VAR_*`. No CI, o workflow `terraform-plan.yml` as injeta a partir de GitHub Secrets. Nenhuma credencial aparece como literal em arquivo versionado.

**Metadata service (IMDS).** O `user_data.sh` utiliza IMDSv2: obtém um token por meio de uma requisição PUT para `http://169.254.169.254/latest/api/token`, com TTL de 21600 segundos, e apresenta esse token no header `X-aws-ec2-metadata-token` ao consultar o hostname público da instância. Esse uso de IMDSv2 pelo script é distinto da imposição de IMDSv2 em nível de instância: o bloco `metadata_options` com `http_tokens = "required"` não está declarado explicitamente no Terraform. Assim, o código não garante, por si só, que IMDSv1 esteja desabilitado; a configuração efetiva depende também dos padrões definidos na conta AWS e das opções da AMI utilizada. Para garantir o uso exclusivo de IMDSv2 independentemente desses padrões, recomenda-se declarar explicitamente `metadata_options` com `http_tokens = "required"` no recurso EC2, além de configurar `http_endpoint = "enabled"`. Essa configuração é um endurecimento recomendado para produção e não uma correção pendente no script de inicialização.

**Exposição residual conhecida (limitação assumida).** As credenciais do banco e do administrador são embutidas no `user_data` da instância pelo `templatefile()`. Isso significa que ficam em texto claro: (a) no atributo `user_data` da EC2, acessível pelo endpoint de metadados da instância (`http://169.254.169.254/latest/user-data`) por quem tiver acesso à instância, e também pelo console AWS; (b) no arquivo `terraform.tfstate`, que armazena valores sensíveis mesmo com `sensitive = true` — a marcação suprime a exibição no plano, não criptografa o estado. Mitigações aplicadas: o state nunca é versionado (`.gitignore`), o SSH deve ser restrito a `/32` e o arquivo `.env.aws` gerado na EC2 fica fora do controle de versão. Em produção, o padrão correto seria recuperar os segredos em tempo de execução via AWS Secrets Manager ou SSM Parameter Store, impor `http_tokens = "required"` nas opções de metadados da instância e habilitar HTTPS.

**Arquivos protegidos.** O `.gitignore` cobre `.env`, `*.tfvars`, `terraform.tfstate*`, `*.pem`, `*.key` e `id_rsa`, impedindo o versionamento acidental de segredos, estado e chaves privadas.

## Escalabilidade

**Limitações atuais (intencionais no contexto do Learn Lab):** instância EC2 única (sem Auto Scaling, sem balanceador), RDS Single-AZ (sem failover), sem NAT Gateway (as subnets privadas não têm saída para a Internet), sem Elastic IP (o IP público muda em stop/start), HTTP sem TLS (ACM indisponível) e credenciais embutidas no `user_data`. Essas restrições decorrem do ambiente educacional e das permissões do LabRole, não de deficiências do desenho.

**Caminho para produção:** RDS Multi-AZ (e, se necessário, réplicas de leitura); Application Load Balancer com Auto Scaling Group de instâncias via launch template; NAT Gateway para egress das subnets privadas; ACM + ALB para HTTPS; Route 53 para DNS personalizado; recuperação de segredos via Secrets Manager; backups automáticos do RDS (`backup_retention_period > 0`) e snapshots finais habilitados; CloudWatch para observabilidade. No Terraform, essas mudanças significariam novos recursos nos módulos `networking` (NAT, rotas privadas) e `compute` (launch template, ASG, ALB), sem alterar o contrato atual dos módulos.

## Custo Estimado

**Premissas:** região `us-east-1`; uso contínuo de 730 horas/mês (On-Demand); RDS Single-AZ; armazenamento raiz da EC2 estimado em 8 GB gp3 para fins de cálculo, não configurado explicitamente no Terraform; tráfego de saída estimado em ~10 GB/mês para uso educacional leve. Os valores abaixo são estimativas aproximadas baseadas em tarifas públicas On-Demand de referência; não constituem uma cotação e podem variar — confirme os preços vigentes antes de qualquer decisão. Sessões do Learn Lab de curta duração reduzem o custo real proporcionalmente às horas executadas.

| Serviço | Tipo/Configuração | Custo estimado (USD/mês) |
|---|---|---|
| EC2 | `t3.medium`, On-Demand, 730 h (≈ US$ 0,0416/h) | ≈ 30,40 |
| RDS PostgreSQL | `db.t3.micro`, Single-AZ, 730 h (≈ US$ 0,017/h) | ≈ 12,40 |
| Armazenamento RDS | 20 GB gp2 (≈ US$ 0,115/GB-mês) | ≈ 2,30 |
| EBS (raiz da EC2) | 8 GB gp3 (≈ US$ 0,08/GB-mês) | ≈ 0,65 |
| Transferência de dados | ~10 GB/mês de saída (≈ US$ 0,09/GB) | ≈ 0,90 |
| **Total estimado** | | **≈ 46–47** |

A estimativa pode ser reproduzida e ajustada no AWS Pricing Calculator. Recomenda-se gerar a estimativa específica com os parâmetros acima e anexar o link compartilhável gerado pela ferramenta na submissão final, pois os valores de referência acima não substituem o cálculo oficial.
