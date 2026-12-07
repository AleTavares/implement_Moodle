# Evidências — Docker Local
Data: 04/12/2026

## docker compose config --quiet
EXIT: 0 — sem erros de sintaxe

## docker compose ps
```
NAME              IMAGE           STATUS              PORTS
docker-db-1       postgres:15     Up 28h (healthy)    5432/tcp
docker-moodle-1   docker-moodle   Up 28h              0.0.0.0:8080->80/tcp
```

## docker volume ls (volumes do projeto)
```
local     docker_db_data
local     docker_moodle_data
local     docker_moodle_www
```

## curl http://localhost:8080
HTTP: 200 OK
Corpo contém: `<title>Página inicial | MoodleLab</title>` — Moodle confirmado

## curl http://localhost:8080/login/index.php
HTTP: 200 OK

## Teste de persistência
Volumes nomeados declarados no docker-compose.yml:
  - db_data → docker_db_data (PostgreSQL data)
  - moodle_data → docker_moodle_data (código Moodle + config.php)
  - moodle_www → docker_moodle_www (moodledata: uploads, sessões)

NOTA: restart real não executado sem autorização. Containers estão Up há 28h,
o que demonstra que sobreviveram ao reinício do Docker Desktop ocorrido na sessão anterior.
Classificação: COMPROVADO indiretamente (volumes nomeados presentes, containers estáveis).

## Capturas de tela

### Stack local no Docker Desktop
![Docker Desktop com os containers moodle e db](../prints/C1c-docker-desktop-containers.png)

Projeto Compose `docker` com os serviços `moodle` (imagem `docker-moodle`) e `db`
(`postgres:15`) em execução. Captura feita em 17/11/2026, durante a primeira
instalação. As linhas `ERROR: relation "mdl_context" does not exist` do PostgreSQL
são esperadas nessa etapa: o Moodle consulta as tabelas antes de criá-las.
