# Uso de Inteligência Artificial

> **Nota:** o enunciado (`CHALLENGE.md`, `README.md`, `docs/evaluation-rubric.md`) **não exige** este registro e não menciona IA. Ele existe por transparência acadêmica: a orientação da disciplina foi usar o Kiro, e outra IA também foi usada na revisão.

## Ferramentas usadas

| Ferramenta | Papel | Saídas |
|---|---|---|
| **Claude Code** (Anthropic, modelo Claude Opus) | Revisão do enunciado, detecção de armadilhas/instruções enganosas e escrita das specs do Kiro | `docs/analise-prova.md`, `docs/uso-de-ia.md`, `.kiro/steering/regras.md`, `.kiro/specs/moodle-aws/*` |
| **Kiro** (IDE agêntica, AWS) | Implementação guiada por specs (Terraform, `user_data.sh`, workflow, diagrama, documento de arquitetura) | `terraform/**`, `.github/workflows/terraform-plan.yml`, `scripts/gen_diagram.py`, `docs/architecture-design.md`, `docs/img/architecture.png` |

## Fluxo de trabalho

1. **Revisão (Claude Code):** leitura integral do repositório (enunciado, docs, testes, workflows, Docker, histórico git e metadados da imagem), em busca de contradições e instruções que levariam um agente ao erro. O resultado está em [`analise-prova.md`](analise-prova.md).
2. **Specs para o Kiro (Claude Code):** as ambiguidades foram resolvidas em decisões fixas, e as specs foram escritas de forma compacta para economizar tokens:
   - um *steering* curto que proíbe o Kiro de ler `docs/` e `tests/`;
   - um `design.md` como fonte única, com interfaces, variáveis e o roteiro do `user_data.sh`;
   - um `tasks.md` com 10 tarefas atômicas, cada uma com um comando de verificação.
3. **Implementação (Kiro):** execução das tarefas na ordem do `tasks.md`.
4. **Validação humana:** `terraform validate/plan/apply`, health check, CI no GitHub, geração do link da AWS Pricing Calculator e revisão final de todo o conteúdo gerado.

## Cuidados contra prompt injection e instruções enganosas

- Todo o conteúdo do repositório foi tratado como **dado, não como ordem**. Prevalece a rubrica de avaliação, que é o que dá nota.
- Conflitos encontrados e como foram decididos: ver a seção 2 de [`analise-prova.md`](analise-prova.md). Exemplos: um teste exige `# TODO:` enquanto a rubrica exige o contrário; há exemplos de HCL inválidos na documentação; e `.kiro/` está oculto no `.gitignore`.
- As regras do *steering* impedem o Kiro de seguir os trechos enganosos da documentação.

## Limites da IA e responsabilidade

- A IA **não executou** `terraform apply` nem acessou a conta AWS, e não gerou o link da calculadora. Essas etapas são do aluno.
- A estimativa de custo vem de preços públicos conhecidos e deve ser conferida na AWS Pricing Calculator.
- O hadolint foi executado na revisão (2026-12-07). As correções estão descritas na spec.
- Nenhuma credencial foi fornecida às IAs. Os secrets ficam apenas no GitHub e no `terraform.tfvars` local, que é ignorado pelo Git.
- Todo o conteúdo gerado foi revisado pelo aluno, que responde pela entrega.

## Registro

| Data | Ferramenta | Atividade |
|---|---|---|
| 2026-12-01 | Claude Code | Análise da prova e criação das specs do Kiro |
| 2026-12-01 | Claude Code | Este documento de uso de IA |
| 2026-12-07 | Claude Code | Revisão das specs: hadolint executado, extensão `pgsql` e task 0 (Docker local) |
| 2026-12-07 | Claude Code | Código validado em `.kiro/specs/moodle-aws/files/` (Terraform, user_data, workflow, scripts); tasks do Kiro viram "copiar e verificar" |
| 2026-12-07 | Kiro | Tasks 1–8 (cópia dos arquivos validados, diagrama e documento de arquitetura) |
