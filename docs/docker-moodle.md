# Ambiente Docker do Moodle

Este documento descreve o ambiente Docker **local** usado para validar o Moodle antes da AWS. Tudo aqui vem dos arquivos reais em `docker/`. Valores de senha não são reproduzidos; veja `docker/.env.example` (valores de exemplo) e crie seu `docker/.env` local, que é ignorado pelo Git.

## Arquivos

| Arquivo | Função |
|---|---|
| `docker/Dockerfile` | Imagem do Moodle |
| `docker/docker-compose.yml` | Moodle + PostgreSQL 15 para uso local |
| `docker/.env.example` | Modelo de variáveis (valores de exemplo, para trocar) |
| `scripts/health-check.sh` | Verificação HTTP do Moodle |

## Dockerfile

- Base `php:8.1-apache`.
- Moodle 4.1 baixado de `download.moodle.org` (branch `stable401`). A versão observada localmente foi 4.1.22+.
- Extensões PHP: `mbstring`, `curl`, `zip`, `simplexml`, `intl`, `pdo_pgsql`, `pgsql`, `gd`, `opcache`, `sodium`. A extensão `pgsql` foi adicionada nesta entrega (o instalador do Moodle exige `pgsql`, além de `pdo_pgsql`).
- Ajustes de PHP: `max_input_vars=5000`, upload e POST de 128M, `memory_limit` 256M, `max_execution_time` 300, opcache configurado.
- Apache com `mod_rewrite`; diretório `/var/moodledata` (0770, `www-data`) e link simbólico `/var/www/moodledata`.

## docker-compose.yml

| Serviço | Imagem | Detalhes |
|---|---|---|
| `db` | `postgres:15` | Healthcheck `pg_isready`; volume `db_data` |
| `moodle` | build do `docker/Dockerfile` | Porta `8080` (host) → `80` (contêiner); só inicia com `db` saudável (`depends_on: service_healthy`); volumes `moodle_data` → `/var/www/html` e `moodle_www` → `/var/moodledata` |

### Como o `.env` é usado

- O `docker-compose.yml` lê `env_file: .env.example` nos dois serviços.
- O `docker/.env` serve para a **interpolação** `${...}` do próprio compose (por exemplo no healthcheck). Sem ele, o compose emite avisos de variável não definida.
- As variáveis `MOODLE_DATABASE_*`, `MOODLE_USERNAME` e similares **não são lidas** pela imagem `php:8.1-apache` (elas existem em imagens como a da Bitnami). O Moodle local foi instalado pelo **instalador web**, informando o banco `db` na tela de instalação. Por isso o `env_file` do Moodle não configura a aplicação sozinho.

## Comandos (a partir da raiz do repositório)

```bash
cp docker/.env.example docker/.env      # edite as senhas
docker compose -f docker/docker-compose.yml config --quiet
docker compose -f docker/docker-compose.yml build
docker compose -f docker/docker-compose.yml up -d
docker compose -f docker/docker-compose.yml ps
bash scripts/health-check.sh http://localhost:8080
```

Acesso: <http://localhost:8080>. Para parar: `docker compose -f docker/docker-compose.yml down` (acrescente `-v` apenas se quiser apagar os dados).

## O que foi executado e comprovado

| Etapa | Situação | Evidência |
|---|---|---|
| `compose config` | Exit code 0 registrado. O arquivo guarda só o título da seção e o código de saída, sem o texto do comando | `docs/evidencias/docker-local.txt` |
| Build da imagem | Executado em 25/11/2026. **Usou cache** (o build do zero original não foi capturado) | `docker-build-image.png` (o log textual do build foi descartado por corrupção de codificação) |
| `compose up -d` | Executado em 25/11/2026 (recriou o contêiner `moodle`) | `docker-compose-up.png` (o log textual foi descartado por corrupção de codificação) |
| `docker compose ps` | `db` saudável e `moodle` ativo (`docker-db-1`, `docker-moodle-1`) | `docs/evidencias/docker-local.txt` (a captura de tela citada antes não existe na pasta) |
| Moodle local | Página do Moodle acessível em `localhost:8080` | Captura mantida só localmente e ignorada pelo Git, por exibir um nome pessoal. A resposta do Moodle local está comprovada em `health-check.png` |
| Health check | Executado em **24/11/2026**, antes da recriação do contêiner de 25/11. Não foi repetido depois | `health-check.png` |
| Testes `pytest` | 64 passed (captura) | `pytest-resumo.png` |

## Uso na AWS

Na EC2, o `user_data.sh` constrói a mesma imagem (`docker build -t moodle-prod:local`) e sobe o contêiner com um `docker-compose.prod.yml` gerado no boot, apontando para o RDS. O PostgreSQL local do compose **não** é usado na AWS. Essa etapa **não foi executada** (não houve `apply`). Ver [`terraform-implementacao.md`](terraform-implementacao.md).

## Pendências e limitações

- `hadolint` (workflow `docker-lint.yml`) não foi executado localmente nem pelo GitHub Actions.
- O health check não foi repetido após a recriação do contêiner.
- Os `.txt` de build e up contêm linhas `NativeCommandError`: ruído do PowerShell ao redirecionar `2>&1`, não falha. Os arquivos têm codificação mista (UTF-8/UTF-16) e não foram regravados.
- Alterações em `docker/Dockerfile` (extensão `pgsql`) e em `scripts/health-check.sh` (fim de linha CRLF para LF) ainda não foram commitadas.
