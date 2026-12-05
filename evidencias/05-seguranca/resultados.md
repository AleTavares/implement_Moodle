# Evidências — Segurança
Data: 04/12/2026

## Credenciais em arquivos commitados
Scan em git ls-files por padrões: .env$, .tfvars$, .tfstate, .pem$, .key$, id_rsa, credentials
Resultado: NENHUM arquivo sensível rastreado

Scan no histórico completo (8 commits):
Resultado: NENHUM arquivo sensível nos commits

## .gitignore — cobertura
✅ .env / .env.* (exceção: .env.example)
✅ *.tfvars
✅ terraform.tfstate / terraform.tfstate.backup
✅ terraform/backend.tf
✅ .terraform/
✅ .terraform.lock.hcl
✅ terraform/tfplan / *.tfplan
✅ *.pem / *.key / id_rsa
✅ backup_*/

## Security Group RDS
Regra ingresso porta 5432: source = sg-097fde7bd15837db7 (SG da EC2)
CidrIp para porta 5432: NENHUM (apenas security_groups)
Resultado: ✅ COMPLIANT — acesso restrito ao SG da EC2, sem 0.0.0.0/0

## Security Group EC2
Porta 80: 0.0.0.0/0 (HTTP público — correto)
Porta 22: 187.0.235.86/32 (SSH restrito a 1 IP)
Resultado: ✅ SSH restrito

## ssh_allowed_cidr no Terraform
Variável sem default + validação cidrhost()
Comentário de aviso: presente no variables.tf
Resultado: ✅ Sem default 0.0.0.0/0, validação ativa

## RDS publicly_accessible
Valor no código: false
Valor no tfstate: false
Verificado na AWS API: PubliclyAccessible: false
Resultado: ✅ COMPLIANT

## Variáveis sensíveis
db_password: sensitive = true ✅
moodle_admin_password: sensitive = true ✅
ec2_public_key: sem sensitive (chave pública — não é segredo) ✅

## Terraform State
terraform.tfstate: protegido pelo .gitignore, não rastreado ✅
Localização: apenas local (backend S3 não ativado — opcional conforme docs)
