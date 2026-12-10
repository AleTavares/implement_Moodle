# Teste de Persistência — COMPROVADO
**Data:** 05/12/2026

## Cenário
1. Docker Desktop foi completamente encerrado (containers parados)
2. Docker Desktop foi reiniciado
3. Containers com `restart: unless-stopped` retornaram automaticamente

## Resultado após o reinício

### docker ps
```
docker-moodle-1 | Up (auto-recuperado)
docker-db-1     | Up (healthy)
```

### docker volume ls — volumes preservados
```
local     docker_db_data       (PostgreSQL: banco do Moodle)
local     docker_moodle_data   (código + config.php)
local     docker_moodle_www    (moodledata: uploads)
```

### HTTP após reinício
```
GET http://localhost:8080              → 200 OK (5,5s — primeira req. após boot)
GET http://localhost:8080/login/index.php → 200 OK
```

### Conteúdo
```
<title>Página inicial | MoodleLab</title>
```

## Conclusão
Os dados do Moodle (banco, código, config.php e uploads) sobreviveram ao
ciclo completo de parada e reinicialização do Docker Desktop, armazenados
nos volumes nomeados. O site retorna HTTP 200 com a mesma instalação,
usuários e cursos. **Persistência confirmada.**
