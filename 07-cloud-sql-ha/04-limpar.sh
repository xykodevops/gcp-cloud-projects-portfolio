#!/usr/bin/env bash
# Limpeza, na estacao. Apaga tudo desta pasta e as VMs de Sydney de 05-migracao-snapshots.
set -uo pipefail
cd "$(dirname "$0")" || exit 1; . ./comum.sh
echo "Vai apagar em definitivo: Cloud SQL $SQL (com os dados e backups), cluster $CL, LoadBalancer, repositorio aus-repo,"
echo "VMs aus-app01 e aus-db01, regra allow-app-port-3000 e a conexao privada da rede."
read -r -p "Confirma? (digite sim) " X; [ "$X" = sim ] || exit 1
kubectl delete service tcb-clinic --ignore-not-found --timeout=180s
g container clusters delete $CL --zone=$ZA --quiet
g sql instances delete $SQL --quiet
g artifacts repositories delete aus-repo --location=$R --quiet
g compute instances delete aus-app01 aus-db01 --zone=$ZA --quiet
g compute firewall-rules delete allow-app-port-3000 --quiet
if g services vpc-peerings delete --service=servicenetworking.googleapis.com --network=default --quiet; then
  g compute addresses delete $FAIXA --global --quiet
else echo "AVISO: o Google segura a conexao privada por um tempo depois de apagar o Cloud SQL. Nao cobra; tente de novo mais tarde."; fi
rm -f "$SENHA" "$KUBECONFIG"
echo "== Conferencia"
g sql instances list; g container clusters list; g artifacts repositories list
for O in instances disks forwarding-rules addresses; do echo "-- $O"; g compute $O list; done
