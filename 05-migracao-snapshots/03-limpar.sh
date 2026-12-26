#!/usr/bin/env bash
# Limpeza, na estacao. Sem argumento: apaga a origem e os snapshots e MANTEM Sydney, usada em 07-cloud-sql-ha.
# "bash 03-limpar.sh tudo": apaga tambem Sydney e a regra de firewall.
set -uo pipefail
cd "$(dirname "$0")" || exit 1; . ./comum.sh
MODO=${1:-origem}
MSG="as VMs usa-application-01 e usa-database-01 e os 2 snapshots"
[ "$MODO" = tudo ] && MSG="$MSG, as VMs aus-app01 e aus-db01 e a regra allow-app-port-3000"
read -r -p "Apagar $MSG? (digite sim) " X; [ "$X" = sim ] || exit 1
gcloud compute instances delete usa-application-01 usa-database-01 --project=$P --zone=$ZU --quiet
gcloud compute snapshots delete usa-application-snapshot usa-database-snapshot --project=$P --quiet
if [ "$MODO" = tudo ]; then
  gcloud compute instances delete aus-app01 aus-db01 --project=$P --zone=$ZA --quiet
  gcloud compute firewall-rules delete allow-app-port-3000 --project=$P --quiet
fi
for R in instances disks snapshots; do echo "== $R"; gcloud compute $R list --project=$P; done
