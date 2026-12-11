#!/usr/bin/env bash
# =============================================================================
# lab-session.sh — tudo o que depende das credenciais temporárias do Learner Lab
#
# Uso (a partir da raiz do repositório):
#   export GH_REPO=<seu-usuario>/<seu-fork>   # NUNCA o repositório do professor
#   ./scripts/lab-session.sh check     # credenciais válidas + instance profile
#   ./scripts/lab-session.sh secrets   # atualiza os secrets do GitHub (rodar a cada sessão)
#   ./scripts/lab-session.sh deploy    # terraform apply + aguarda Moodle + dispara workflows
#   ./scripts/lab-session.sh status    # nova sessão do lab: atualiza DNS e testa o Moodle
#   ./scripts/lab-session.sh destroy   # remove toda a infraestrutura
#
# Pré-requisitos: aws CLI, terraform, gh (autenticado), curl.
# Credenciais: cole o bloco "AWS CLI" do portal (AWS Details) em ~/.aws/credentials.
# Variáveis: terraform/terraform.tfvars preenchido (copiado do .example).
# =============================================================================
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TF_DIR="$ROOT/terraform"
TFVARS="$TF_DIR/terraform.tfvars"

die() { echo "ERRO: $*" >&2; exit 1; }

# Lê o valor de uma variável string do terraform.tfvars (formato: nome = "valor")
tfvar() {
  sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"\(.*\)\"[[:space:]]*$/\1/p" "$TFVARS" | head -n1
}

require_repo() {
  [ -n "${GH_REPO:-}" ] || die "defina GH_REPO=<seu-usuario>/<seu-fork> (o origin aponta para o template do professor)"
  gh repo view "$GH_REPO" >/dev/null || die "repositório $GH_REPO não encontrado ou sem acesso"
}

cmd_check() {
  command -v aws >/dev/null || die "aws CLI não instalada"
  command -v terraform >/dev/null || die "terraform não instalado"
  aws sts get-caller-identity --query Arn --output text \
    || die "credenciais inválidas/expiradas: copie de novo o bloco AWS CLI do portal para ~/.aws/credentials"
  [ -f "$TFVARS" ] || die "crie $TFVARS a partir de terraform.tfvars.example"
  local profile
  profile="$(tfvar lab_instance_profile_name)"
  profile="${profile:-LabInstanceProfile}"
  if aws iam get-instance-profile --instance-profile-name "$profile" >/dev/null 2>&1; then
    echo "OK: instance profile '$profile' existe"
  else
    echo "Instance profiles disponíveis:"
    aws iam list-instance-profiles --query 'InstanceProfiles[].InstanceProfileName' --output text
    die "ajuste lab_instance_profile_name em $TFVARS para um dos nomes acima"
  fi
}

cmd_secrets() {
  require_repo
  cmd_check
  local k v
  for k in aws_access_key_id aws_secret_access_key aws_session_token; do
    v="$(aws configure get "$k")" || die "$k ausente em ~/.aws/credentials"
    printf '%s' "$v" | gh secret set "$(echo "$k" | tr '[:lower:]' '[:upper:]')" -R "$GH_REPO"
  done
  for k in db_username db_password moodle_admin_password ec2_public_key ssh_allowed_cidr; do
    v="$(tfvar "$k")"
    [ -n "$v" ] || die "$k vazio em $TFVARS"
    printf '%s' "$v" | gh secret set "$(echo "$k" | tr '[:lower:]' '[:upper:]')" -R "$GH_REPO"
  done
  echo "OK: 8 secrets atualizados em $GH_REPO"
}

# Espera o Moodle responder (o boot da EC2 + build da imagem + install levam ~10-15 min)
wait_moodle() {
  local url="$1" i
  for i in $(seq 1 60); do
    if "$ROOT/scripts/health-check.sh" "$url" >/dev/null 2>&1; then
      echo "OK: Moodle respondendo em $url"
      return 0
    fi
    echo "aguardando Moodle ($i/60) em $url ..."
    sleep 30
  done
  die "Moodle não respondeu em 30 min. Veja: ssh ec2-user@<dns> 'sudo tail -50 /var/log/user-data.log'"
}

moodle_url() { echo "http://$(terraform -chdir="$TF_DIR" output -raw ec2_public_dns)"; }

cmd_deploy() {
  require_repo
  cmd_check
  terraform -chdir="$TF_DIR" init -input=false
  terraform -chdir="$TF_DIR" apply -input=false -auto-approve
  local url
  url="$(moodle_url)"
  wait_moodle "$url"
  "$ROOT/scripts/health-check.sh" "$url"
  gh workflow run terraform-plan.yml -R "$GH_REPO"
  gh workflow run health-check.yml -R "$GH_REPO" -f moodle_url="$url"
  echo "OK: workflows disparados. Acompanhe com: gh run list -R $GH_REPO"
  echo "Moodle: $url  (usuário admin)"
}

cmd_status() {
  cmd_check
  # Após nova sessão do lab a EC2 volta com outro DNS: atualiza o state sem recriar nada
  terraform -chdir="$TF_DIR" apply -refresh-only -input=false -auto-approve >/dev/null
  wait_moodle "$(moodle_url)"
}

cmd_destroy() {
  cmd_check
  terraform -chdir="$TF_DIR" destroy -input=false -auto-approve
}

case "${1:-}" in
  check) cmd_check ;;
  secrets) cmd_secrets ;;
  deploy) cmd_deploy ;;
  status) cmd_status ;;
  destroy) cmd_destroy ;;
  *) sed -n '2,16p' "$0"; exit 1 ;;
esac
