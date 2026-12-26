#!/usr/bin/env bash
# Parte 3: confere o token do Moodle e guarda no Secret Manager.
# O token nao aparece na tela, no historico nem em arquivo.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
IP=$(moodle_ip); echo "Moodle: http://$IP/"
C=$(curl -s -m 15 -o /dev/null -w '%{http_code}' "http://$IP/" || true)
[ "$C" = 200 ] || [ "$C" = 303 ] || para "o Moodle respondeu HTTP $C; rode 02-conferir-moodle.sh"
read -rsp "Cole o token do Moodle e tecle Enter (nada aparece): " T; echo
T=$(printf %s "$T" | tr -d '[:space:]')
[[ $T =~ ^[0-9a-f]{32}$ ]] || para "o token deve ter 32 caracteres (0-9, a-f); vieram ${#T}"

# Chamada sem dados: nao cria usuario. Com token e funcao certos, o Moodle reclama so do parametro.
RESP=$(printf 'wstoken=%s&wsfunction=core_user_create_users&moodlewsrestformat=json' "$T" \
  | curl -s -m 20 --data @- "http://$IP/webservice/rest/server.php")
case "$RESP" in
  *invalidparameter*) echo "Token valido e autorizado para criar usuarios" ;;
  *invalidtoken*) para "token invalido; gere outro em Manage tokens" ;;
  *) para "o Moodle respondeu: ${RESP:-nada (REST desligado?)}" ;;
esac

g services enable secretmanager.googleapis.com run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com
existe g secrets describe $SEG || g secrets create $SEG --replication-policy=user-managed --locations=$R
printf %s "$T" | g secrets versions add $SEG --data-file=-
unset T RESP
existe g iam service-accounts describe $SA || g iam service-accounts create $SAN --display-name="Funcao de onboarding"
insiste g secrets add-iam-policy-binding $SEG --member=serviceAccount:$SA --role=roles/secretmanager.secretAccessor --format=none \
  || para "nao consegui dar acesso ao segredo"
echo "OK parte 3"
