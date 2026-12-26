#!/usr/bin/env bash
# Apaga os 2 buckets e a chave da service account. O projeto e a conta ficam.
set -euo pipefail
PROJ="${PROJETO:?defina: export PROJETO=id-do-projeto}"; SA="automation@${PROJ}.iam.gserviceaccount.com"
KEY="$HOME/.gcp-lab-keys/automation.json"
read -r -p "Apagar os buckets $PROJ-01 e -02 e a chave da SA? (digite sim) " R
[ "$R" = "sim" ] || exit 1
for B in "$PROJ-01" "$PROJ-02"; do
  if gcloud storage buckets describe "gs://$B" --project="$PROJ" >/dev/null 2>&1; then
    gcloud storage rm --recursive "gs://$B" --project="$PROJ"
  fi
done
if [ -s "$KEY" ]; then
  KID=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["private_key_id"])' "$KEY")
  gcloud iam service-accounts keys delete "$KID" --iam-account="$SA" --project="$PROJ" --quiet
  rm -f "$KEY"
fi
echo "== Buckets restantes:"; gcloud storage buckets list --project="$PROJ" --format='value(name)'
echo "== Chaves de usuario restantes:"
gcloud iam service-accounts keys list --iam-account="$SA" --project="$PROJ" --managed-by=user --format='value(name.basename())'
