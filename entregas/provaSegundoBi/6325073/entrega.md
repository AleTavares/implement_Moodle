
# Entrega — Prova do Segundo Bimestre (Parte Prática)

**Aluno:** Pedro Otávio Ferreira Alves
**RA:** 6325073
**Data de entrega:** 10/12/2026

## Fork do Desafio

- URL do fork: https://github.com/pedrozk123/implement_Moodle
- Branch principal com a solução: feature/terraform-aws
- [Commit final](https://github.com/pedrozk123/implement_Moodle/commit/45fad2c2ec2c6fa4af951d3a686fa0d676d2d29f)

## Evidências

Todas as evidências, códigos e documentos estão disponíveis no fork do projeto.

### Entregável 1 — Docker Local

- [x] [Moodle rodando em localhost:8080](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/moodle%20rodando%20local.png)
- [x] [Containers Docker rodando](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/containers%20rodando.png)

### Entregável 2 — Terraform

- [x] [Módulo Networking](https://github.com/pedrozk123/implement_Moodle/tree/feature/terraform-aws/terraform/modules/networking)
- [x] [Módulo Compute](https://github.com/pedrozk123/implement_Moodle/tree/feature/terraform-aws/terraform/modules/compute)
- [x] [Script user_data.sh](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/terraform/modules/compute/user_data.sh)
- [x] [Módulo Database](https://github.com/pedrozk123/implement_Moodle/tree/feature/terraform-aws/terraform/modules/database)
- [x] [Terraform Format](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20fmt.png)
- [x] [Terraform Validate](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20validate.png)
- [x] [Terraform Plan](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20plan.png)
- [x] [Terraform Apply](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20apply.png)
- [x] [Docker rodando na AWS](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/docker%20rodando%20aws.png)
- [x] [Instalação automática do Moodle na AWS](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/moodle%20instalacao%20aws.png)
- [x] [Moodle funcionando na AWS](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/moodle%20rodando%20aws.png)
- [x] [Terraform Destroy](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20destroy.png)

### Entregável 3 — Documento de Arquitetura

- [x] [Documento architecture-design.md](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/docs/architecture-design.md)
- [x] [Diagrama da arquitetura](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/docs/img/architecture-design.png)

### Entregável 4 — CI/CD

- [x] [Workflow terraform-plan.yml](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/.github/workflows/terraform-plan.yml)
- [x] [Terraform Plan executado no GitHub Actions](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20plan%20github%20actions.png)
- [x] [GitHub Actions aprovado](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/github%20actions%20aprovado.png)
- [x] [Comentário automático do Terraform Plan](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/terraform%20plan%20comentario%20pr.png)
- [x] [Pull Request de validação do projeto](https://github.com/pedrozk123/implement_Moodle/pull/1)

### Entregável 5 — Kiro e Kiro Workflows

- [x] [Spec do módulo Compute](https://github.com/pedrozk123/implement_Moodle/tree/feature/terraform-aws/.kiro/specs/compute)
- [x] [Requirements](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/.kiro/specs/compute/requirements.md)
- [x] [Design](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/.kiro/specs/compute/design.md)
- [x] [Tasks](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/.kiro/specs/compute/tasks.md)
- [x] [Evidência da criação da Spec](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/kiro%20spec%20compute.png)
- [x] [Evidência do Workflow concluído](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/kiro%20workflow%20concluido.png)

Foi executado o workflow investigate para analisar a integração dos módulos Terraform, a configuração Docker, os pipelines CI/CD e as práticas de segurança. A investigação auxiliou na revisão técnica da solução e na identificação de pontos de melhoria, sem realizar alterações automáticas na infraestrutura.

### Entregável 6 — Organização e Boas Práticas

- [x] [73 testes automatizados aprovados](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/screenshots/pytest%20testes%20aprovados.png)
- [x] [Histórico de commits semânticos](https://github.com/pedrozk123/implement_Moodle/commits/feature/terraform-aws/)
- [x] [README atualizado](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/README.md)
- [x] [Arquivo .gitignore](https://github.com/pedrozk123/implement_Moodle/blob/feature/terraform-aws/.gitignore)

## Observações

A infraestrutura foi provisionada na região us-east-1 do AWS Academy Learner Lab, utilizando uma instância EC2 t3.micro e um banco RDS PostgreSQL privado.

A instalação do Moodle foi automatizada por meio do script user_data.sh e do Docker Compose.

Durante o desenvolvimento, foram realizados ajustes na configuração Docker, na instalação automatizada do Moodle e nos workflows de CI/CD.

O Docker Lint foi configurado para permitir avisos não bloqueantes do Hadolint.

Após a validação do Moodle na AWS, os recursos foram removidos utilizando terraform destroy para preservar os créditos do laboratório. Portanto, a URL pública utilizada durante os testes não está mais disponível.

As credenciais temporárias do AWS Academy podem expirar, sendo necessário atualizá-las para novas execuções do Terraform Plan no GitHub Actions.

## Ferramentas de IA utilizadas

- Kiro: elaboração da Spec do módulo Compute, execução da primeira tarefa e revisão técnica por meio do workflow investigate.
- ChatGPT: apoio no planejamento, implementação, revisão de código, resolução de erros, testes e documentação.

As sugestões das ferramentas foram analisadas e ajustadas manualmente durante o desenvolvimento, considerando as restrições do AWS Academy e os requisitos da avaliação.
