#!/usr/bin/env bash
# Limpeza, na estacao.
set -uo pipefail
cd "$(dirname "$0")" || exit 1; . ./comum.sh
read -r -p "Apagar o LB do site, o IP, os 2 servicos Cloud Run, os 2 repositorios e as VMs cliente-paris e cliente-oregon? (digite sim) " X
[ "$X" = sim ] || exit 1
pkill -f 'ssh.*-D 127.0.0.1:108[12]' || true
c() { g compute "$@" --quiet; }
c forwarding-rules delete site-frontend-global --global
c target-http-proxies delete lb-site-httpproxy --global
c url-maps delete lb-site-global --global
c backend-services delete site-backend-global --global
c network-endpoint-groups delete sneg-site-finland --region=$RF
c network-endpoint-groups delete sneg-site-usa --region=$RU
c addresses delete site-global-ip --global
g run services delete site-finland --region=$RF --quiet
g run services delete site-usa --region=$RU --quiet
g artifacts repositories delete finland-repo --location=$RF --quiet
g artifacts repositories delete usa-repo --location=$RU --quiet
c instances delete cliente-paris --zone=europe-west9-a
c instances delete cliente-oregon --zone=us-west1-b
echo "== Conferencia"
for R in forwarding-rules addresses instances; do echo "-- $R"; g compute $R list; done
g run services list; g artifacts repositories list
echo "Buckets (o do Cloud Build guarda so o codigo enviado):"; g storage buckets list --format='value(name)'
