# Runbook de Rollback — Moodle Challenge

**Projeto:** implement_Moodle  
**Aluno:** Matheus Mantovani | RA: 1120245

## Estratégia de Rollback

O deploy do Moodle usa estratégia **Recreate** (stop → rm → run). Em caso de falha, o rollback segue:

### Passo 1 — Identificar a versão estável anterior

```bash
aws ecr describe-images \
  --repository-name moodle-challenge \
  --region us-east-1 \
  --query 'sort_by(imageDetails, &imagePushedAt)[-2].imageTags' \
  --output text
```

### Passo 2 — SSH na EC2 e executar rollback

```bash
ssh -i ~/.ssh/moodle-challenge-key ubuntu@<EC2_IP>

# Na EC2:
REGISTRY="<ACCOUNT_ID>.dkr.ecr.us-east-1.amazonaws.com"
PREV_TAG="sha-<HASH_ANTERIOR>"

aws ecr get-login-password --region us-east-1 \
  | docker login --username AWS --password-stdin "$REGISTRY"

docker stop moodle || true
docker rm moodle || true
docker run -d \
  --name moodle \
  -p 80:80 \
  --restart unless-stopped \
  --env-file /opt/moodle/.env \
  "$REGISTRY/moodle-challenge:$PREV_TAG"
```

### Passo 3 — Validar

```bash
curl -sf http://localhost/login/index.php | grep -q "Moodle" && echo "OK" || echo "FALHA"
```

## Migrações de Banco

Para rollback de migrações de schema, o Moodle usa o padrão Expand-Contract:
1. Nunca remover colunas no mesmo deploy que as deixa de usar
2. Manter compatibilidade backward pelo menos 1 versão
3. Snapshots RDS antes de cada migração de schema

## MTTR Alvo

| Cenário | MTTR alvo |
|---------|-----------|
| Rollback de container | < 2 minutos |
| Rollback de migração DB | < 15 minutos |
| Restauração de snapshot RDS | < 30 minutos |
