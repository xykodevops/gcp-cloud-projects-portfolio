#!/usr/bin/env bash
# Parte 3, na estacao: failover do Cloud SQL, medindo a aplicacao durante a troca.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
ANTES=$(sql_campo gceZone); LB=$(kubectl get svc tcb-clinic -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
echo "Zona primaria ANTES: $ANTES"
read -r -p "Iniciar o failover? A aplicacao fica fora por alguns segundos (digite sim) " X; [ "$X" = sim ] || exit 1
LOG=$(mktemp)
( U=""; while :; do C=$(curl -s -m 4 -o /dev/null -w '%{http_code}' "http://$LB" || true); [ "$C" != "$U" ] && echo "$(date +%T) HTTP $C"; U=$C; sleep 1; done ) > "$LOG" & M=$!
trap 'kill $M 2>/dev/null || true' EXIT
echo "$(date +%T) failover iniciado"
g sql instances failover $SQL --quiet
echo "$(date +%T) failover concluido"
for _ in $(seq 60); do [ "$(curl -s -m 4 -o /dev/null -w '%{http_code}' "http://$LB" || true)" = 200 ] && break; sleep 3; done; sleep 5
echo "== Aplicacao durante o failover"; cat "$LOG"
echo "Zona primaria ANTES : $ANTES"
echo "Zona primaria DEPOIS: $(sql_campo gceZone)  (secundaria: $(sql_campo secondaryGceZone))"
g sql operations list --instance=$SQL --filter='operationType=FAILOVER' --limit=3
[ "$(sql_campo gceZone)" != "$ANTES" ] && echo "OK parte 3" || echo "ATENCAO: a zona ainda nao mudou; espere um minuto e confira na console"
