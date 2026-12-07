# Changelog — Implantação e Validação AWS

Este documento registra as atualizações de documentação realizadas após a implantação e validação efetiva do Moodle na AWS.

> **Atualização de 06/12/2026:** as entradas abaixo registram o estado da documentação em dezembro de 2026, logo após a implantação, e não foram reescritas. Desde então: (1) uma auditoria somente leitura em 06/12/2026 não localizou os recursos do estado Terraform na conta AWS atualmente autenticada, que é diferente da conta registrada no estado, e não foi possível confirmar se foram destruídos, encerrados ou permanecem em outra conta; (2) o `README.md` não diz mais "Recursos permanecem na AWS"; (3) o incidente da chave `vockey` está classificado como PARCIALMENTE MITIGADO, com rotação e revogação não comprovadas e risco residual INDETERMINADO; (4) a seção "Validação do Moodle na AWS (implantação real)" do índice de evidências foi unificada com "Implantação e validação na AWS"; (5) o `docs/SECURITY-INCIDENT.md` foi reescrito. A situação atual está em `docs/SECURITY-INCIDENT.md`, `docs/architecture-design.md` e `docs/evidencias/README.md`.

## Data: Dezembro de 2026

### Resumo das Mudanças

A documentação foi atualizada para refletir que o projeto **passou da validação estática para implantação real na AWS**, incluindo validação do Moodle funcionando.

---

## Arquivos Atualizados

### 1. `docs/architecture-design.md`

**Mudanças principais:**
- ✅ Atualizado o status no cabeçalho: de "não foi executado `terraform apply`" para "**provisionado na AWS com `terraform apply`**"
- ✅ Adicionada nova seção completa: **"Validação da Implantação Real"**
  - Resumo da implantação (data, região, método)
  - Componentes implantados (EC2, Container Docker, RDS)
  - Validações executadas (5 validações detalhadas)
  - Limitações e lacunas da validação (7 itens não executados)
  - Divergências entre planejado e implementado (nenhuma encontrada)
  - **Questão de segurança identificada** (chave SSH comprometida)
  - Recomendação de mitigação com procedimento detalhado
  - Próximos passos recomendados

**Validações documentadas:**
1. Execução do `user_data.sh` (validado via SSH)
2. Correção do `wwwroot` (backup criado, atualização manual)
3. Teste de redirecionamento HTTP (curl retornou 303 correto)
4. Acesso via navegador (Moodle carregado)
5. Login administrativo (bem-sucedido, painel exibido)

**Referência à evidência visual:** `docs/evidencias/15-moodle-admin-dashboard.png`

---

### 2. `docs/evidencias/README.md`

**Mudanças principais:**
- ✅ Adicionada nova seção: **"Implantação e validação na AWS"**
  - 6 atividades de validação listadas
  - Referência à evidência visual `15-moodle-admin-dashboard.png`
- ✅ Atualizada seção: **"Lacunas e ressalvas"**
  - Movido `terraform apply` de "não executado" para executado
  - Movido `user_data.sh` de "nunca rodou" para "executado na EC2"
  - Adicionado item sobre chave SSH comprometida
  - Registrado que `terraform plan` não foi executado antes do `apply`
  - Registrado que `terraform destroy` não foi executado
  - Registrado que logs do apply não foram salvos

**Nova seção adicionada:**
```markdown
## Validação do Moodle na AWS (implantação real)
| Validação | Arquivo | Observações |
|---|---|---|
| Painel administrativo do Moodle após login | 15-moodle-admin-dashboard.png | ... |
```

---

### 3. `README.md`

**Mudanças principais:**
- ✅ Atualizada tabela "Status desta entrega"
  - Terraform: de "validado estaticamente" para "**validado estaticamente e provisionado na AWS**"
  - Adicionada linha: `terraform apply` **Executado**
  - Adicionada linha: `terraform plan` **Não executado** antes do apply
  - Adicionada linha: `terraform destroy` **Não executado**
  - Adicionada linha: **Moodle na AWS** validado funcionando
  - Adicionada linha: **Questão de segurança** sobre chave SSH comprometida

**Status antes:**
```
| `terraform plan` / `apply` / `destroy` | **Não executados** |
```

**Status registrado naquela data (substituído em 06/12/2026):**
```
| `terraform apply` | **Executado.** Recursos provisionados... |
| `terraform plan` | **Não executado** antes do `apply` |
| `terraform destroy` | **Não executado.** Recursos permanecem na AWS |
| Moodle na AWS | **Validado funcionando.** Container rodando... |
```

---

### 4. `docs/SECURITY-INCIDENT.md` (Novo)

**Arquivo criado:** Documento dedicado ao incidente de segurança

**Conteúdo:**
- Resumo do incidente (chave SSH RSA comprometida)
- Impacto e riscos
- Ações recomendadas (7 passos detalhados, **aguardando autorização**)
  1. Revisar logs de acesso
  2. Gerar novo par de chaves
  3. Importar nova chave para AWS
  4. Atualizar configuração Terraform
  5. Executar `terraform apply`
  6. Remover chave comprometida
  7. Atualizar documentação
- Alternativa menos disruptiva (adicionar chave manualmente)
- Prevenção futura (5 recomendações)
- Status atual (nenhuma ação tomada automaticamente)

**Importante:** Nenhuma operação de segurança foi executada automaticamente. O documento apenas registra a recomendação e aguarda autorização explícita.

---

## Evidência Visual Registrada

### `docs/evidencias/15-moodle-admin-dashboard.png`

**Descrição:** Captura de tela do painel administrativo do Moodle após login bem-sucedido.

**Conteúdo visível:**
- Título: "Welcome, Admin!" com emoji de mão acenando
- Seção "Timeline" com filtros (Next 7 days, Sort by dates, Search)
- Mensagem: "No in-progress courses"
- Seção "Calendar" exibindo December 2026
  - Dia destacado: 4 (sexta-feira)
  - Botão "New event"
  - Navegação de meses

**Significado:** Comprova que:
- Login administrativo foi bem-sucedido
- Interface do Moodle está funcional
- Aplicação está respondendo corretamente
- Integração com banco de dados funcionando (calendar e timeline são consultas ao DB)

---

## Validações NÃO Executadas (Registradas como Pendentes)

As seguintes validações **não foram executadas** e estão claramente registradas como lacunas:

1. ❌ `terraform plan` antes do `apply`
2. ❌ `terraform destroy`
3. ❌ Health check automatizado (`scripts/health-check.sh` contra DNS público)
4. ❌ Logs completos do `terraform apply`
5. ❌ Logs do `user_data.sh` durante o boot
6. ❌ Teste de carga ou desempenho
7. ❌ Validação de alta disponibilidade
8. ❌ Configuração de monitoramento (CloudWatch)

**Transparência:** Todas as lacunas estão explicitamente documentadas em `docs/architecture-design.md` e `docs/evidencias/README.md`.

---

## Correções e Intervenções Manuais Realizadas

### 1. Correção do `wwwroot`

**Problema identificado:**\
- O parâmetro `$CFG->wwwroot` no arquivo `/var/www/html/config.php` apontava para um DNS público antigo.

**Procedimento realizado:**
1. Backup criado: `config.php.bak`
2. Edição manual do `wwwroot` para DNS público atual
3. Validação por curl: HTTP 303 com `Location` correto

**Área de melhoria:**\
- O `user_data.sh` poderia ser melhorado para detectar e configurar automaticamente o DNS público correto da instância.

---

## Questão de Segurança

### Chave SSH Comprometida

**Status (dezembro de 2026):** Identificada e documentada, mas **não mitigada**. **Status em 06/12/2026:** PARCIALMENTE MITIGADO, com rotação e revogação não comprovadas e risco residual INDETERMINADO

**Ações pendentes:** Aguardando autorização explícita para:
- Revisar logs de acesso SSH
- Gerar e importar nova chave
- Atualizar Terraform
- Recriar instância ou adicionar nova chave manualmente
- Remover chave comprometida

**Documento de referência:** [`docs/SECURITY-INCIDENT.md`](docs/SECURITY-INCIDENT.md)

---

## Checklist de Atualização

- ✅ `docs/architecture-design.md` atualizado com seção de validação real
- ✅ `docs/evidencias/README.md` atualizado com evidências de implantação
- ✅ `README.md` atualizado com novo status
- ✅ `docs/SECURITY-INCIDENT.md` criado
- ✅ Evidência visual `15-moodle-admin-dashboard.png` registrada
- ✅ Todas as lacunas explicitamente documentadas
- ✅ Questão de segurança registrada sem expor credenciais
- ✅ Nenhuma operação de infraestrutura executada automaticamente
- ✅ Transparência mantida (separação clara entre planejado/validado/executado)

---

## Próximos Passos Recomendados

1. **Revisar e aprovar** as atualizações de documentação
2. **Decidir sobre a questão de segurança:**\
   - Executar procedimento de rotação de chave (ver `SECURITY-INCIDENT.md`)
   - Ou adiar para momento apropriado
3. **Capturar evidências textuais adicionais** (se autorizado):
   - `terraform show`
   - Logs do `user_data.sh`
   - Executar `health-check.sh` contra DNS público
4. **Executar `terraform destroy`** (quando autorizado)
5. **Considerar commit** das atualizações de documentação

---

## Observações Importantes

- ✅ **Nenhum código Terraform foi alterado**
- ✅ **Nenhum recurso AWS foi modificado ou destruído**
- ✅ **Nenhum comando Git foi executado**
- ✅ **Nenhuma credencial, senha ou token foi exposto**
- ✅ **Transparência total:** diferenças entre planejado, validado e executado estão claras
- ✅ **Recomendações de segurança registradas, mas não executadas automaticamente**

---

## Conformidade com Restrições

Todas as restrições especificadas foram respeitadas:

| Restrição | Status |
|---|---|
| Apenas ler e atualizar documentação | ✅ Respeitado |
| Não executar `terraform apply/destroy` | ✅ Respeitado |
| Não executar comandos que alterem recursos AWS | ✅ Respeitado |
| Não reiniciar ou modificar containers | ✅ Respeitado |
| Não alterar código da aplicação ou Terraform | ✅ Respeitado |
| Não executar comandos Git | ✅ Respeitado |
| Não expor senhas, tokens ou credenciais | ✅ Respeitado |
| Registrar questão de segurança sem reproduzir chave | ✅ Respeitado |
| Não executar rotação de credenciais automaticamente | ✅ Respeitado |

---

**Fim do Changelog**
