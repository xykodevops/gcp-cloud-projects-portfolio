#!/usr/bin/env bash
# Parte 4: publica a funcao em Python no Cloud Run e testa.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
IP=$(moodle_ip)
existe g secrets versions access latest --secret=$SEG || para "rode antes o 03-token.sh"
# O build usa a conta padrao do Compute
N=$(g projects describe $P --format='value(projectNumber)')
g projects add-iam-policy-binding $P --member=serviceAccount:$N-compute@developer.gserviceaccount.com \
  --role=roles/run.builder --condition=None --format=none
g run deploy $FN --source=backend --function=receive_request --base-image=python313 --region=$R \
  --service-account=$SA --set-secrets=MOODLE_TOKEN=$SEG:latest --set-env-vars=MOODLE_SERVER=$IP \
  --allow-unauthenticated --max-instances=2 --quiet
U=$(fn_url); echo "Funcao: $U"
echo "== Teste: cria um usuario ficticio no Moodle"
RESP=$(curl -s -m 60 -w ' [HTTP %{http_code}]' -F inputName=Teste -F inputLastname=Automacao \
  -F "inputEmail=teste.$(date +%H%M%S)@example.com" "$U")
echo "$RESP"
[[ $RESP == *"HTTP 200"* ]] || para "veja o log: gcloud run services logs read $FN --region=$R --project=$P --limit=20"
echo "OK parte 4"
