#!/usr/bin/env bash
# Parte 1, na estacao: ambiente de origem em Oregon. COBRA (centavos por hora).
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
APP=material/app.zip
[ -s $APP ] || { echo "PARE: falta $PWD/$APP (app Node.js que le DB_HOST e DB_PASSWORD do ambiente)"; exit 1; }
gcloud services enable compute.googleapis.com --project=$P
existe gcloud compute firewall-rules describe allow-app-port-3000 --project=$P || \
  gcloud compute firewall-rules create allow-app-port-3000 --project=$P --network=default --allow=tcp:3000 \
    --source-ranges=0.0.0.0/0 --target-tags=clinic-app
for VM in usa-application-01 usa-database-01; do
  TAG=(); [ $VM = usa-application-01 ] && TAG=(--tags=clinic-app)
  existe gcloud compute instances describe $VM --project=$P --zone=$ZU || \
    gcloud compute instances create $VM --project=$P --zone=$ZU --machine-type=e2-micro --network=default "${TAG[@]}" \
      --image-family=debian-12 --image-project=debian-cloud --boot-disk-size=10GB --boot-disk-type=pd-balanced
done
echo "== Banco"
mkdir -p "$(dirname "$SENHA")"; chmod 700 "$(dirname "$SENHA")"
[ -s "$SENHA" ] || (umask 077; openssl rand -hex 16 > "$SENHA")
[ -s material/esquema.sql ] || { echo "PARE: falta material/esquema.sql (cria o banco clinic)"; exit 1; }
espera_ssh usa-database-01 $ZU
gcloud compute scp vm/db-setup.sh material/esquema.sql usa-database-01:~ --project=$P --zone=$ZU --quiet
s usa-database-01 $ZU 'bash db-setup.sh' < "$SENHA"
echo "== Aplicacao"
espera_ssh usa-application-01 $ZU
T=$(mktemp -d)
s usa-database-01 $ZU 'sudo cat /var/lib/mysql/ca.pem' | sed -n '/BEGIN CERT/,/END CERT/p' > "$T/db-ca.pem"
[ -s "$T/db-ca.pem" ] || { echo "PARE: nao li o certificado do MySQL"; exit 1; }
gcloud compute scp vm/app-setup.sh $APP "$T/db-ca.pem" usa-application-01:~ --project=$P --zone=$ZU --quiet
s usa-application-01 $ZU "bash app-setup.sh $(ip usa-database-01 $ZU "$PRIV")" < "$SENHA"
abre_app "$(ip usa-application-01 $ZU "$PUB")"
echo "OK parte 1: cadastre ao menos um paciente antes da parte 2"
