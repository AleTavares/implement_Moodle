# Tarefa: finalizar o desafio Moodle Docker AWS

Leia antes: CHALLENGE.md, docs/evaluation-rubric.md, .kiro/steering/learnlab.md e .kiro/specs/.
Rode `git pull`. Execute as etapas em ordem. Se algo falhar, mostre o erro, corrija e repita.
Nunca invente resultado, print, link ou valor. Nunca peça credenciais no chat e nunca commite
.env, *.tfvars, chaves ou tfstate. Não crie recursos IAM, Route 53, ACM ou CloudFront.

## 1. Docker local
- Crie docker/.env a partir de docker/.env.example.
- Na pasta docker: `docker compose --env-file .env up -d --build`.
- Acesse http://localhost:8080, conclua a instalação do Moodle se o instalador abrir
  (banco PostgreSQL, host db) e rode scripts/health-check.sh http://localhost:8080.
- Rode `docker compose restart` e confirme que os dados persistiram.
- Salve as saídas reais em docs/evidencias/.

## 2. Corrigir o user_data.sh (problema conhecido)
- A imagem bitnami/moodle:4 não é confiável (o Bitnami restringiu as imagens gratuitas e o
  Moodle deles não suporta PostgreSQL). Remova-a.
- No lugar: instalar git, clonar https://github.com/biel334/implement_Moodle, fazer
  `docker build` de docker/Dockerfile e subir o contêiner na porta 80:80, com volumes
  nomeados para /var/www/html e /var/moodledata e restart unless-stopped.
- Instalar o Moodle automaticamente com `php admin/cli/install.php --non-interactive
  --agree-license` (como www-data), usando o RDS (pgsql) e wwwroot = DNS público da EC2
  (obter via IMDSv2). Esperar o RDS responder antes.
- A senha do admin deve vir de uma variável Terraform sensitive (sem senha fixa no código).
- Lembre que o arquivo passa por templatefile(): escape ${} do bash como $${}.
- Verifique o limite de 16 KB do user_data.

## 3. CI/CD
- docker-lint: rode o hadolint e corrija o Dockerfile ou ignore só as regras justificadas.
- terraform-plan.yml: confira os secrets e passe a nova variável da senha do admin (secret).
- Rode `terraform fmt -recursive`, `terraform init -backend=false` e `terraform validate`.

## 4. Deploy no Learner Lab
- Eu vou colar as credenciais em ~/.aws/credentials. Valide com `aws sts get-caller-identity`.
- Confirme que o instance profile LabInstanceProfile existe.
- Crie terraform.tfvars local (gere chave SSH se não houver; ssh_allowed_cidr = meu IP /32).
- `terraform plan`, mostre o resumo e `terraform apply`.
- Aguarde o boot, rode o health-check no DNS da EC2. Se falhar, veja /var/log/user-data.log.
- Salve outputs e resultados em docs/evidencias/.

## 5. GitHub Actions
- Me diga quais secrets cadastrar: AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY,
  AWS_SESSION_TOKEN, TF_DB_PASSWORD, TF_EC2_PUBLIC_KEY e o da senha do admin.
- Depois do push, me oriente a rodar terraform-plan e health-check (workflow_dispatch).

## 6. Documentação
- Atualize docs/architecture-design.md para refletir o código real (sem bitnami).
- Na seção de custo, peça que eu gere a estimativa em https://calculator.aws e te envie o link
  e os valores; use somente os que eu enviar.
- Rode `pytest` e confira cada item da rubrica, listando o que ficou pendente.
- Escreva docs/relatorio.md com o que foi feito e comprovado.

## 7. Entrega
- Mostre `git status`, confirme que não há segredos, faça commit e push na main.
- Só depois que eu confirmar que as evidências e os workflows estão ok: `terraform destroy`.
