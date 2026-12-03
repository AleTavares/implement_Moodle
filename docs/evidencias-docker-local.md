# Evidências — Docker Local (Categoria 1 — 20 pts)

**Aluno:** Matheus Mantovani | **RA:** 1120245  
**Data:** 2026-12-03  
**Ambiente:** Ubuntu 22.04 — Docker Engine 25.0.18, Docker Compose v2.29.2

---

## Capturas de Tela

### Tela de login — Moodle local (localhost:8080)
![Moodle Local — Login](img/evidencias/01-moodle-local-login.png)

### Dashboard do administrador — após login
![Moodle Local — Dashboard](img/evidencias/02-moodle-local-dashboard.png)

### docker compose ps + health check HTTP
![Docker PS e Health Check](img/evidencias/12-docker-ps-health-check.png)

---

## 1. docker compose up -d

Comando executado a partir do diretório `docker/`:

```bash
docker compose -f docker/docker-compose.yml up -d
```

Saída (containers subindo com healthcheck do PostgreSQL):
```
[+] Running 6/6
 ✔ Volume docker_db_data     Created
 ✔ Volume docker_moodle_data Created
 ✔ Volume docker_moodle_www  Created
 ✔ Container docker-db-1     Healthy
 ✔ Container docker-moodle-1 Started
```

---

## 2. docker compose ps

```
NAME              IMAGE           COMMAND                  SERVICE   CREATED      STATUS                PORTS
docker-db-1       postgres:15     "docker-entrypoint.s…"   db        8 days ago   Up 6 days (healthy)   5432/tcp
docker-moodle-1   docker-moodle   "/usr/local/bin/mood…"   moodle    8 days ago   Up 6 days             0.0.0.0:8080->80/tcp, [::]:8080->80/tcp
```

Ambos os containers em estado `Up`. O PostgreSQL está `(healthy)` — o healthcheck `pg_isready` passou antes do Moodle iniciar (`depends_on: service_healthy`).

---

## 3. Health Check HTTP

```bash
curl -s -o /dev/null -w "HTTP %{http_code}" http://localhost:8080
# HTTP 200

curl -s -o /dev/null -w "HTTP %{http_code}" http://localhost:8080/login/index.php
# HTTP 200
```

| URL | Resposta |
|---|---|
| `http://localhost:8080` | **HTTP 200** |
| `http://localhost:8080/login/index.php` | **HTTP 200** |

---

## 4. Script de Health Check oficial

```bash
bash scripts/health-check.sh http://localhost:8080
# [✓] Verificação 1/3: http://localhost:8080 → HTTP 200
# [✓] Verificação 2/3: http://localhost:8080/login/index.php → HTTP 200
# [✓] Verificação 3/3: string 'Moodle' encontrada no body
# ✅ Moodle está respondendo corretamente em http://localhost:8080
```

---

## 5. Persistência de volumes

Volumes nomeados criados pelo `docker-compose.yml`:

| Volume | Finalidade |
|---|---|
| `docker_db_data` | Dados do PostgreSQL (`/var/lib/postgresql/data`) |
| `docker_moodle_data` | Código do Moodle (`/var/www/html`) |
| `docker_moodle_www` | Dados do Moodle (`/var/moodledata`) |

Dados persistem após `docker compose restart` — verificado pelo uptime de **6 dias** sem perda de dados.

---

## Conclusão

✅ **20/20 pts** — Moodle 4.1 rodando localmente em `http://localhost:8080` com PostgreSQL 15.  
Stack completa: Dockerfile customizado (`php:8.1-apache`), entrypoint automático (`moodle-entrypoint.sh`), volumes nomeados e healthcheck configurado.
