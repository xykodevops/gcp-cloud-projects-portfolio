#!/usr/bin/env bash
# Parte 5: publica o formulario em um bucket publico, apontando para a funcao.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
U=$(fn_url); [ -n "$U" ] || para "a funcao nao existe; rode antes o 04-backend.sh"
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp frontend/*.html "$T/"; sed -i "s#__FUNCTION_URL__#$U#" "$T/index.html"
existe g storage buckets describe gs://$FRONT || \
  g storage buckets create gs://$FRONT --location=$R --uniform-bucket-level-access --no-public-access-prevention
g storage cp "$T"/*.html gs://$FRONT/ --cache-control=no-cache
g storage buckets update gs://$FRONT --web-main-page-suffix=index.html --web-error-page=404.html
g storage buckets add-iam-policy-binding gs://$FRONT --member=allUsers --role=roles/storage.objectViewer --format=none
S=https://storage.googleapis.com/$FRONT/index.html
C=; for i in 1 2 3 4 5 6; do C=$(curl -s -o /dev/null -w '%{http_code}' $S); [ "$C" = 200 ] && break; sleep 10; done
[ "$C" = 200 ] || para "o formulario respondeu HTTP $C"
echo "Formulario: $S"
echo "OK parte 5"
