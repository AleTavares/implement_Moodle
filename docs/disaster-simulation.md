# Simulação de Desastre — Moodle Challenge

**Aluno:** Matheus Mantovani | RA: 1120245

## Cenários simulados

### Cenário 1 — Container Moodle para de responder

**Causa simulada:** OOM (Out of Memory) — container reinicia sozinho  
**Detecção:** Health check do pipeline falha após deploy  
**Mitigação:** `--restart unless-stopped` garante restart automático  
**RTO:** < 2 minutos (restart automático)

### Cenário 2 — Falha de conectividade com o RDS

**Causa simulada:** Security Group do RDS bloqueia a EC2  
**Detecção:** Moodle exibe erro de banco de dados na tela de login  
**Mitigação:** Verificar regras do SG: porta 5432 do SG da EC2 deve estar autorizada  
**RTO:** < 5 minutos (correção manual do SG via console AWS)

### Cenário 3 — Deploy com imagem corrompida

**Causa simulada:** Push de imagem sem testes  
**Detecção:** Health check falha após `docker run`  
**Mitigação:** Pipeline CD bloqueia deploy se health check falhar; rollback para sha anterior  
**RTO:** < 3 minutos (rollback automático via runbook)

### Cenário 4 — Expiração de credenciais do Learner Lab

**Causa simulada:** Token AWS expira durante o pipeline  
**Detecção:** Pipeline falha com `ExpiredToken` no step de login ECR  
**Mitigação:** Atualizar secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN` antes de cada execução  
**RTO:** < 5 minutos (atualização manual dos secrets)

## Lições aprendidas

1. `--restart unless-stopped` é essencial para resiliência básica sem orquestrador
2. Health checks automatizados reduzem TTD de minutos para segundos
3. Credenciais temporárias do Learner Lab são o maior vetor de falha não-técnica no pipeline
4. Snapshots RDS antes de migrações de schema são obrigatórios
