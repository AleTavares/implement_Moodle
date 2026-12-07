# Guia do Projeto: Moodle na AWS com Docker e Terraform

Material de estudo para a prova teórica. Explica a arquitetura e como o projeto foi construído, do zero até a entrega.

---

## 1. O que o projeto faz, em uma frase

Coloca o **Moodle** (plataforma de cursos on-line) para funcionar **na nuvem da AWS**, com a infraestrutura **descrita em código** (Terraform) e a aplicação rodando **em contêiner** (Docker).

O projeto tem duas partes:

| Parte | Onde roda | Ferramenta | Para que serve |
|---|---|---|---|
| Ambiente local | No meu computador | Docker Compose | Testar o Moodle antes de ir para a nuvem |
| Ambiente na nuvem | AWS, região `us-east-1` | Terraform + Docker | Rodar o Moodle de verdade, acessível pela internet |

---

## 2. Conceitos básicos

| Conceito | Explicação simples |
|---|---|
| **Moodle** | Sistema de ensino a distância (LMS). Usei a versão 4.1, que precisa de PHP e de um banco de dados. |
| **Docker / contêiner** | Uma "caixa" que leva a aplicação com tudo que ela precisa (PHP, Apache, extensões). Roda igual em qualquer máquina. |
| **Imagem Docker** | A "receita pronta" do contêiner, gerada a partir do `Dockerfile`. |
| **Docker Compose** | Sobe vários contêineres juntos (aqui: Moodle + PostgreSQL) com um único comando. |
| **Infraestrutura como Código (IaC)** | Em vez de criar servidores clicando no console, escrevo arquivos que descrevem a infraestrutura. O código pode ser revisado, versionado e repetido. |
| **Terraform** | Ferramenta de IaC. Lê os arquivos `.tf` e cria, altera ou apaga os recursos na AWS. |
| **Estado do Terraform** (`terraform.tfstate`) | Arquivo em que o Terraform anota o que ele criou. É assim que ele sabe o que alterar ou destruir depois. |
| **CI/CD (GitHub Actions)** | Robôs que rodam verificações automáticas no GitHub a cada push ou pull request. |
| **AWS Learner Lab** | Conta AWS de estudo, com créditos limitados, credenciais que expiram em poucas horas e algumas permissões bloqueadas (por exemplo, criar usuários e roles IAM). |

---

## 3. A arquitetura na AWS

### 3.1 Desenho simplificado

```
                 Internet (usuários)
                        |
                        v
               [ Internet Gateway ]
                        |
+---------------------- VPC 10.0.0.0/16 (us-east-1) ----------------------+
|                                                                          |
|  Subnet PÚBLICA 1  10.0.1.0/24 (us-east-1a)                              |
|    +-----------------------------------+                                 |
|    |  EC2 t3.micro (Amazon Linux 2023) |  <- Security Group "sg-app"     |
|    |   Docker -> contêiner Moodle :80  |     entra: 80 (todos), 22 (/32) |
|    +-----------------------------------+                                 |
|                        |  porta 5432 (só de dentro da VPC)                |
|                        v                                                 |
|  Subnet PRIVADA 1  10.0.11.0/24 (us-east-1a)                             |
|    +-----------------------------------+                                 |
|    |  RDS PostgreSQL 15 (db.t3.micro)  |  <- Security Group "sg-db"      |
|    |  sem acesso pela internet         |     entra: 5432 só do sg-app    |
|    +-----------------------------------+                                 |
|                                                                          |
|  Subnet PÚBLICA 2  10.0.2.0/24 (us-east-1b)   -> reserva, vazia          |
|  Subnet PRIVADA 2  10.0.12.0/24 (us-east-1b)  -> exigida pelo RDS        |
+--------------------------------------------------------------------------+
```

O diagrama oficial, com os ícones da AWS, está em `docs/img/arquitetura-moodle-aws.png`.

### 3.2 O caminho de uma requisição

1. O usuário digita o endereço público da EC2 no navegador.
2. A requisição entra na VPC pelo **Internet Gateway**.
3. A **route table pública** encaminha para a subnet pública, onde está a **EC2**.
4. O **Security Group da EC2** só deixa passar a porta 80 (HTTP).
5. O contêiner do **Moodle** recebe a requisição e consulta o **RDS** na porta 5432, pela rede interna da VPC.
6. O **RDS** responde, porque o Security Group dele só aceita conexões que vêm do Security Group da EC2.
7. O Moodle devolve a página para o usuário.

### 3.3 Cada componente

| Componente | O que é | Configuração usada | Por quê |
|---|---|---|---|
| **VPC** | Rede privada isolada dentro da AWS | `10.0.0.0/16` | É o "terreno" onde ficam todos os recursos |
| **Subnets públicas** (2) | Partes da VPC com saída para a internet | `10.0.1.0/24` e `10.0.2.0/24`, em duas zonas | A EC2 precisa ser acessível pela internet |
| **Subnets privadas** (2) | Partes da VPC sem rota para a internet | `10.0.11.0/24` e `10.0.12.0/24`, em duas zonas | O banco fica escondido. O RDS exige subnets em pelo menos 2 zonas |
| **Internet Gateway** | A "porta" da VPC para a internet | Ligado à VPC | Sem ele nada entra nem sai da VPC |
| **Route tables** | Tabelas que dizem para onde vai o tráfego | Pública: `0.0.0.0/0` para o IGW. Privada: só rota local | Separa o que é público do que é privado |
| **NAT Gateway** | Daria saída à internet para as subnets privadas | **Não usado** | O banco não precisa de internet, e o NAT custa por hora |
| **EC2** | Servidor virtual | `t3.micro` (2 vCPU, 1 GiB), Amazon Linux 2023, disco `gp3` de 20 GB criptografado | Roda o Docker com o Moodle. `t3.micro` por orientação do professor e custo |
| **RDS** | Banco de dados gerenciado pela AWS | PostgreSQL `15.19`, `db.t3.micro`, `gp3` 20 GB criptografado, `publicly_accessible = false` | A AWS cuida do banco. Mesma versão principal do ambiente local |
| **Security Group `sg-app`** | Firewall da EC2 | Entrada: 80 para todos; 22 só do meu IP (`/32`). Saída: liberada | Expõe só o necessário |
| **Security Group `sg-db`** | Firewall do RDS | Entrada: 5432 **somente** do `sg-app` | Só a EC2 fala com o banco |
| **IAM** | Permissões | Reuso do `LabInstanceProfile` (data source) | O Learner Lab não deixa criar roles |
| **Key Pair** | Chave para acesso SSH | `vockey` no início; `moodle-new` na reimplantação | Permite entrar na EC2 para manutenção |

### 3.4 Segurança aplicada

- **Banco escondido:** RDS em subnet privada, sem IP público e sem rota para a internet.
- **Menor privilégio na rede:** cada Security Group libera só as portas necessárias. O banco aceita apenas a EC2.
- **SSH restrito:** a variável `ssh_allowed_cidr` não tem valor padrão e o código rejeita `0.0.0.0/0`.
- **Senhas fora do código:** `db_password` e `moodle_admin_password` são variáveis `sensitive`, sem valor padrão, preenchidas no `terraform.tfvars` local ou por `TF_VAR_*`.
- **`.gitignore`:** impede o commit de `.env`, `*.tfvars`, `terraform.tfstate` e chaves `.pem`.
- **Criptografia em repouso:** disco da EC2 e armazenamento do RDS criptografados.
- **IMDSv2 obrigatório na EC2:** protege os metadados da instância.

**Riscos aceitos, por limite do Lab:** HTTP sem TLS (não há certificado nem domínio), estado do Terraform local com senhas em texto claro, senhas passando pelo `user_data`, porta 80 aberta para todos (exigência do desafio).

### 3.5 Custo estimado

AWS Pricing Calculator, `us-east-1`, On-Demand, 730 horas/mês: **cerca de US$ 28,78/mês** (EC2 US$ 9,19 + RDS US$ 15,44 + IPv4 público US$ 3,65 + transferência US$ 0,50). As maiores economias vieram de não usar NAT Gateway nem Elastic IP e de escolher as menores classes.

---

## 4. Como o Terraform foi organizado

O código fica em `terraform/` e foi dividido em **três módulos**. Um módulo é um "bloco" reutilizável com uma responsabilidade.

```
terraform/
├── versions.tf      -> versão do Terraform e do provider AWS, região us-east-1
├── main.tf          -> chama os três módulos e liga um ao outro
├── variables.tf     -> entradas (senhas, IP do SSH, nome da chave...)
├── outputs.tf       -> saídas: ec2_public_dns, rds_endpoint, vpc_id
└── modules/
    ├── networking/  -> VPC, subnets, IGW, route tables, security groups
    ├── database/    -> RDS PostgreSQL e DB subnet group
    └── compute/     -> EC2 e o script user_data.sh
```

**Como os módulos conversam** (a saída de um é a entrada do outro):

1. `networking` cria a rede e entrega os IDs das subnets e dos Security Groups.
2. `database` recebe as subnets privadas e o `sg-db` e entrega o endereço do banco.
3. `compute` recebe a subnet pública, o `sg-app` e o endereço do banco, e cria a EC2.

O Terraform descobre essa ordem sozinho pelas dependências. Por isso o RDS é criado antes da EC2.

**Os comandos do Terraform:**

| Comando | O que faz |
|---|---|
| `terraform init` | Baixa o provider da AWS e prepara a pasta |
| `terraform fmt -check -recursive` | Confere se o código está formatado no padrão |
| `terraform validate` | Confere se a sintaxe e as referências estão corretas (não acessa a AWS) |
| `terraform plan` | Mostra o que **seria** criado, alterado ou apagado, sem mexer em nada |
| `terraform apply` | Executa o plano e cria os recursos de verdade |
| `terraform destroy` | Apaga tudo o que o Terraform criou |

---

## 5. Como o Moodle sobe sozinho na EC2 (`user_data.sh`)

O `user_data.sh` é um script que a AWS executa **automaticamente no primeiro boot** da EC2. O Terraform preenche as variáveis do script (endereço do banco, senhas, URL do repositório) com `templatefile()`.

Passo a passo do script:

1. Cria **2 GB de swap**, porque a `t3.micro` tem só 1 GiB de RAM e o build do Moodle precisa de mais memória.
2. Instala **Docker** e **Git**.
3. Instala o **Docker Compose** v2, conferindo o arquivo baixado com SHA-256.
4. **Clona o repositório** do projeto em `/opt/moodle`.
5. **Espera o RDS** aceitar conexões na porta 5432.
6. **Constrói a imagem** `moodle-prod:local` a partir do `docker/Dockerfile`.
7. Gera um `docker-compose.prod.yml` e **sobe o contêiner** na porta 80.
8. **Instala o Moodle** por linha de comando (`install.php`), só se ainda não estiver instalado.
9. **Valida** com `curl` que o Moodle responde na porta 80.

Assim, depois do `terraform apply`, basta esperar de 10 a 15 minutos e abrir o endereço da EC2.

---

## 6. O ambiente local com Docker

Antes de ir para a nuvem, o Moodle foi testado no computador:

- `docker/Dockerfile`: parte da imagem `php:8.1-apache`, instala as extensões PHP que o Moodle exige (por exemplo `pgsql`, `pdo_pgsql`, `intl`, `gd`, `sodium`, `opcache`) e baixa o Moodle 4.1.
- `docker/docker-compose.yml`: sobe dois serviços, `db` (PostgreSQL 15, com healthcheck) e `moodle` (porta `8080` do computador para a `80` do contêiner).
- Comando: `docker compose -f docker/docker-compose.yml up -d`, e acesso em `http://localhost:8080`.
- Verificação: `bash scripts/health-check.sh http://localhost:8080`.

**Ponto importante:** a mesma imagem validada localmente é a que roda na EC2. Isso diminui a chance de "funciona na minha máquina, mas não no servidor".

---

## 7. Como o projeto foi desenvolvido (linha do tempo)

1. **Fork do template** do professor para a minha conta no GitHub.
2. **Docker local:** validação do `docker compose`, build da imagem, subida dos contêineres e health check. Foi preciso adicionar a extensão PHP `pgsql` ao `Dockerfile`.
3. **Planejamento com Kiro Specs** (`.kiro/specs/`): antes de programar, escrevi `requirements.md` (o que precisa ser feito), `design.md` (como fazer) e `tasks.md` (passo a passo). Há uma spec do projeto todo (`moodle-aws`) e uma do módulo `networking`.
4. **Consultas somente leitura à AWS** para justificar as escolhas: AMIs disponíveis, zonas, tipos de instância, versões do PostgreSQL e opções de disco `gp3`. As capturas estão em `docs/evidencias/`.
5. **Escrita dos módulos Terraform** (`networking`, `database`, `compute`) e do `user_data.sh`.
6. **Validação estática:** `terraform fmt`, `init -backend=false` e `validate`. Também há 64 testes automatizados com `pytest` em `tests/`.
7. **Kiro Workflow `moodle-validation`:** execução automatizada de checagens (Docker, Terraform, recursos proibidos, busca de segredos, revisão do módulo). Captura em `docs/evidencias/kiro-workflow.png`.
8. **Primeira implantação na AWS** (`terraform apply`): EC2, RDS e rede criados. Foi preciso corrigir à mão o `wwwroot` do Moodle, que apontava para um endereço antigo.
9. **Documentação da arquitetura** em `docs/architecture-design.md`, com diagrama, decisões, segurança e custo.
10. **Incidente de segurança:** uma chave privada SSH foi exposta. Registrei o caso em `docs/SECURITY-INCIDENT.md` e fiz uma auditoria somente leitura. A conta do Lab tinha mudado, e os recursos da primeira implantação não foram encontrados na conta nova.
11. **Revisão da documentação:** correção de acentos corrompidos (problema de codificação), referências quebradas e afirmações sem prova.
12. **CI/CD no GitHub Actions:** configuração das secrets da AWS e correção de três problemas nos workflows (detalhes na seção 8). No fim, os quatro workflows passaram.
13. **Reimplantação final:** chave SSH nova (`moodle-new`), `plan` (21 recursos), `apply`, Moodle respondendo com HTTP 200, health check no GitHub com sucesso e `terraform destroy` para não gastar créditos.

---

## 8. Os workflows de CI/CD

Ficam em `.github/workflows/`:

| Workflow | Quando roda | O que verifica | Resultado |
|---|---|---|---|
| `terraform-validate.yml` | Push/PR na `main` que altere `terraform/` ou o próprio workflow; ou manual | `init`, `fmt -check` e `validate` | ✅ |
| `terraform-plan.yml` | PR que altere `terraform/`; ou manual (`workflow_dispatch`) | Faz login na AWS com as secrets e roda `terraform plan` | ✅ |
| `docker-lint.yml` | Push/PR que altere `docker/` ou o próprio workflow; ou manual | `hadolint` no `Dockerfile` e validação do `docker-compose.yml` | ✅ |
| `health-check.yml` | Manual, informando a URL do Moodle | Roda `scripts/health-check.sh` contra a URL | ✅ |

**Problemas encontrados e como resolvi** (bom para explicar na prova):

- **Workflow inválido:** o `terraform-validate.yml` usava `hashFiles()` no `if` do job, onde o GitHub não aceita essa função. Removi a condição.
- **Workflows que não disparavam:** os filtros `paths` só olhavam `terraform/**` ou `docker/**`. Acrescentei o próprio arquivo do workflow e o `workflow_dispatch` (botão "Run workflow").
- **Secrets no lugar errado:** coloquei as credenciais em um *Environment*, mas o job não declarava esse environment. Mudei para *Repository secrets*.
- **Lint quebrando sem mudança no código:** a tag `latest` do `hadolint` passou para uma versão nova com uma regra nova (SC2336, sobre `cp -r`). Troquei para `cp -R` e fixei a versão `v2.16.1`. Lição: fixar versões das ferramentas no CI.

---

## 9. Decisões e trocas (por que escolhi assim)

| Decisão | Vantagem | Desvantagem aceita |
|---|---|---|
| EC2 `t3.micro` em vez de `t3.medium` | Custo menor; orientação do professor | Pouca memória; precisei de swap e o build fica mais lento |
| Sem NAT Gateway | Economia (o NAT cobra por hora) | Subnets privadas sem internet, o que não faz falta para o RDS |
| RDS gerenciado em vez de banco dentro da EC2 | Backup, atualizações e disponibilidade a cargo da AWS | Custa mais que um contêiner de banco |
| Duas zonas de disponibilidade | Exigência do RDS; prepara para alta disponibilidade | A segunda subnet pública fica vazia |
| Estado do Terraform local | Simples, adequado ao Lab | Sem trava nem backup; em produção, usar S3 + DynamoDB |
| Moodle em Docker na EC2 | Mesma imagem do teste local | Uma única instância, sem balanceador |

**Como evoluiria para produção:** Application Load Balancer com HTTPS, Auto Scaling Group com várias EC2, `moodledata` em armazenamento compartilhado (EFS), RDS Multi-AZ com backups, gerenciador de segredos e backend remoto do Terraform.

---

## 10. Perguntas prováveis na prova (com resposta curta)

**Por que o banco fica em subnet privada?**
Para não ser acessível pela internet. Só a EC2 consegue falar com ele, pela porta 5432, porque o Security Group do RDS aceita apenas o Security Group da EC2.

**Qual a diferença entre subnet pública e privada?**
A pública tem rota `0.0.0.0/0` para o Internet Gateway. A privada só tem a rota local da VPC.

**Para que servem duas zonas de disponibilidade?**
O RDS exige um DB subnet group com subnets em pelo menos duas zonas. Também é a base para alta disponibilidade no futuro.

**O que é o `user_data.sh`?**
Um script que roda no primeiro boot da EC2. Ele instala o Docker, baixa o projeto, constrói a imagem e sobe o Moodle sem intervenção manual.

**Qual a diferença entre `plan` e `apply`?**
O `plan` só mostra o que vai mudar. O `apply` executa as mudanças na AWS.

**Para que serve o `terraform.tfstate` e por que ele não vai para o Git?**
Ele registra o que o Terraform criou. Não vai para o Git porque contém dados sensíveis, como senhas em texto claro e IDs de recursos.

**Por que dividir o Terraform em módulos?**
Organização e reuso: cada módulo tem uma responsabilidade (rede, banco, servidor), e os módulos se ligam pelas saídas e entradas.

**Como as senhas são protegidas?**
Ficam fora do código, em variáveis `sensitive` sem valor padrão, e os arquivos que as contêm (`.tfvars`, `.env`) estão no `.gitignore`.

**Por que não há NAT Gateway?**
O banco não precisa acessar a internet, e o NAT Gateway tem custo por hora.

**O que é um Security Group?**
Um firewall virtual ligado ao recurso, com regras de entrada e saída por porta e origem.

**O que é IaC e qual a vantagem?**
Infraestrutura descrita em código. Vantagens: repetível, revisável, versionada no Git e fácil de destruir e recriar.

**O que fazer se uma chave privada vazar?**
Considerar a chave comprometida, criar uma chave nova, trocar nas instâncias, revogar a antiga e revisar os logs de acesso. No projeto, a reimplantação já usou uma chave nova (`moodle-new`). A revogação da antiga ficou pendente e está documentada.

**Por que fixar a versão de ferramentas no CI?**
Porque uma versão nova pode trazer regras novas e quebrar o pipeline sem nenhuma mudança no código, como aconteceu com o `hadolint`.

---

## 11. Onde encontrar cada coisa

| Assunto | Arquivo |
|---|---|
| Documento oficial de arquitetura | `docs/architecture-design.md` |
| Diagrama | `docs/img/arquitetura-moodle-aws.png` |
| Código Terraform | `terraform/` |
| Script de boot da EC2 | `terraform/modules/compute/user_data.sh` |
| Docker | `docker/Dockerfile`, `docker/docker-compose.yml` |
| Specs do Kiro | `.kiro/specs/moodle-aws/`, `.kiro/specs/networking/` |
| Evidências (capturas e registros) | `docs/evidencias/README.md` |
| Incidente de segurança | `docs/SECURITY-INCIDENT.md` |
| Workflows | `.github/workflows/` |
| Testes | `tests/` (`pytest tests/ -v`) |