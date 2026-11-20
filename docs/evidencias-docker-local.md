# Evidências — Docker Local

**Data:** 2026-10-24
**Aluno:** Matheus Mantovani | RA: 1120245

## docker compose ps

```
NAME              IMAGE           COMMAND                  SERVICE   CREATED        STATUS                  PORTS
docker-db-1       postgres:15     "docker-entrypoint.s…"   db        13 hours ago   Up 13 hours (healthy)   5432/tcp
docker-moodle-1   docker-moodle   "docker-php-entrypoi…"   moodle    13 hours ago   Up 13 hours             0.0.0.0:8080->80/tcp, [::]:8080->80/tcp
```

## Health Check

- GET http://localhost:8080 → 302
- GET http://localhost:8080/login/index.php → 200

## Conclusão

Moodle rodando localmente com sucesso em http://localhost:8080 via Docker Compose (Moodle + PostgreSQL 15).
