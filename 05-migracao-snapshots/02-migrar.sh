#!/usr/bin/env bash
# Parte 2, na estacao: Oregon -> Sydney por snapshots.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh; INI=$(date +%s)
if ! existe gcloud compute snapshots describe usa-database-snapshot --project=$P; then
  N=$(s usa-database-01 $ZU "sudo mysql -N -e 'SELECT COUNT(*) FROM clinic.patient'" | tr -dc 0-9)
  echo "Pacientes na origem: $N"; [ "${N:-0}" -gt 0 ] || { echo "PARE: cadastre ao menos um paciente"; exit 1; }
fi
echo "== 1. Parando a origem"
gcloud compute instances stop usa-application-01 usa-database-01 --project=$P --zone=$ZU
echo "== 2. Snapshots"
for X in application database; do
  existe gcloud compute snapshots describe usa-$X-snapshot --project=$P || \
    gcloud compute disks snapshot usa-$X-01 --snapshot-names=usa-$X-snapshot --project=$P --zone=$ZU
done
echo "== 3. Discos e VMs em Sydney"
cria() { # VM, snapshot, opcoes
  local VM=$1 SN=$2; shift 2
  existe gcloud compute disks describe $VM --project=$P --zone=$ZA || \
    gcloud compute disks create $VM --source-snapshot=$SN --type=pd-balanced --project=$P --zone=$ZA
  existe gcloud compute instances describe $VM --project=$P --zone=$ZA || \
    gcloud compute instances create $VM --project=$P --zone=$ZA --machine-type=e2-micro --network=default \
      --disk=name=$VM,boot=yes,mode=rw,auto-delete=yes "$@"
}
cria aus-db01 usa-database-snapshot
cria aus-app01 usa-application-snapshot --tags=clinic-app
echo "== 4. Aplicacao de Sydney apontando para o banco de Sydney"
espera_ssh aus-db01 $ZA
s aus-db01 $ZA "systemctl is-active mysql; sudo mysql -e 'SELECT COUNT(*) AS pacientes FROM clinic.patient'"
espera_ssh aus-app01 $ZA
s aus-app01 $ZA "sudo sed -i s/^DB_HOST=.*/DB_HOST=$(ip aus-db01 $ZA "$PRIV")/ /etc/clinic.env; sudo grep ^DB_HOST /etc/clinic.env; sudo systemctl restart clinic; sleep 4; systemctl is-active clinic"
abre_app "$(ip aus-app01 $ZA "$PUB")"
gcloud compute instances list --project=$P
echo "Tempo da migracao: $(( ($(date +%s)-INI)/60 )) min"
echo "OK parte 2"
