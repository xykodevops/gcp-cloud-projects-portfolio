#!/usr/bin/env bash
# Projeto, faturamento, service account e chave. Pode rodar de novo sem duplicar.
set -euo pipefail
PROJ="${PROJETO:?defina: export PROJETO=id-do-projeto}"
# Projeto ja existente, de onde sai a conta do gcloud e a de faturamento (e o nome da configuracao do gcloud)
ORIGEM="${PROJETO_ORIGEM:?defina: export PROJETO_ORIGEM=projeto-existente}"; CONF="$PROJ"
SA="automation@${PROJ}.iam.gserviceaccount.com"
KEY="$HOME/.gcp-lab-keys/automation.json"

echo "== 1. Configuracao gcloud separada ($CONF)"
CONTA=$(gcloud config get account --configuration="$ORIGEM" 2>/dev/null)
[ -n "$CONTA" ] || { echo "Sem conta na configuracao $ORIGEM"; exit 1; }
if gcloud config configurations describe "$CONF" >/dev/null 2>&1; then
  gcloud config configurations activate "$CONF"
else
  gcloud config configurations create "$CONF"
fi
gcloud config set account "$CONTA"

echo "== 2. Projeto $PROJ"
gcloud projects describe "$PROJ" >/dev/null 2>&1 || gcloud projects create "$PROJ" --name="Lab Google Cloud"
gcloud config set project "$PROJ"
gcloud config set compute/region us-central1
gcloud config set compute/zone us-central1-a

echo "== 3. Faturamento (mesma conta do $ORIGEM)"
BA=$(gcloud billing projects describe "$ORIGEM" --format='value(billingAccountName.basename())')
[ -n "$BA" ] || { echo "Sem conta de faturamento no $ORIGEM"; exit 1; }
gcloud billing projects link "$PROJ" --billing-account="$BA" --format='value(billingEnabled)'

echo "== 4. APIs"
gcloud services enable iam.googleapis.com cloudresourcemanager.googleapis.com \
  storage.googleapis.com cloudasset.googleapis.com --project="$PROJ"

echo "== 5. Service account automation + Storage Admin"
gcloud iam service-accounts describe "$SA" --project="$PROJ" >/dev/null 2>&1 || \
  gcloud iam service-accounts create automation --display-name=automation --project="$PROJ"
for i in 1 2 3 4 5 6; do
  if gcloud projects add-iam-policy-binding "$PROJ" --member="serviceAccount:$SA" \
      --role=roles/storage.admin --condition=None >/dev/null; then break; fi
  [ "$i" = 6 ] && { echo "Falhou ao conceder o papel"; exit 1; }
  echo "SA ainda propagando, tentando de novo..."; sleep 10
done

echo "== 6. Chave JSON em ~/.gcp-lab-keys"
mkdir -p "$HOME/.gcp-lab-keys"; chmod 700 "$HOME/.gcp-lab-keys"
[ -s "$KEY" ] || (umask 077; gcloud iam service-accounts keys create "$KEY" --iam-account="$SA" --project="$PROJ")
chmod 600 "$KEY"

echo "== Conferencia"
gcloud projects describe "$PROJ" --format='value(projectId,lifecycleState)'
gcloud projects get-iam-policy "$PROJ" --flatten='bindings[].members' \
  --filter="bindings.members:serviceAccount:$SA" --format='table(bindings.role,bindings.members)'
echo "OK"
