#!/usr/bin/env bash
# Parte 2, na estacao: Load Balancer global com NEGs serverless. COBRA POR HORA.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
c() { g compute "$@"; }
S=--load-balancing-scheme=EXTERNAL_MANAGED
echo "== NEGs"
neg() { existe c network-endpoint-groups describe $1 --region=$2 || \
  c network-endpoint-groups create $1 --region=$2 --network-endpoint-type=serverless --cloud-run-service=$3; }
neg sneg-site-finland $RF site-finland
neg sneg-site-usa $RU site-usa
echo "== Backend global"
existe c backend-services describe site-backend-global --global || c backend-services create site-backend-global --global $S
BE=$(c backend-services describe site-backend-global --global --format='value(backends[].group)')
add() { grep -q "$1" <<<"$BE" || c backend-services add-backend site-backend-global --global \
  --network-endpoint-group=$1 --network-endpoint-group-region=$2; }
add sneg-site-finland $RF
add sneg-site-usa $RU
echo "== URL map, proxy, IP e regra de entrada"
existe c url-maps describe lb-site-global --global || c url-maps create lb-site-global --default-service=site-backend-global --global
existe c target-http-proxies describe lb-site-httpproxy --global || c target-http-proxies create lb-site-httpproxy --url-map=lb-site-global --global
existe c addresses describe site-global-ip --global || c addresses create site-global-ip --ip-version=IPV4 --global
existe c forwarding-rules describe site-frontend-global --global || \
  c forwarding-rules create site-frontend-global --global $S --address=site-global-ip --target-http-proxy=lb-site-httpproxy --ports=80
IP=$(lb_ip); echo "IP do LB: $IP  (a propagacao leva alguns minutos)"
for _ in $(seq 60); do
  C=$(curl -s -m 8 -o /dev/null -w '%{http_code}' "http://$IP" || true); [ "$C" = 200 ] && break; printf '%s ' "$C"; sleep 10
done
echo; [ "$C" = 200 ] || { echo "ATENCAO: ainda respondendo $C; espere e teste http://$IP"; exit 1; }
echo "Aplicacao: http://$IP"; echo "OK parte 2"
