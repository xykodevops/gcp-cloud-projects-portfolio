#!/usr/bin/env bash
# Passo 1, na estacao: VM de origem com Apache, VM de migracao e cluster GKE. COBRA POR HORA.
set -euo pipefail
P=${PROJETO:?defina: export PROJETO=id-do-projeto}; Z=us-west1-a
existe() { "$@" >/dev/null 2>&1; }

echo "== APIs"
gcloud services enable compute.googleapis.com container.googleapis.com artifactregistry.googleapis.com \
  cloudresourcemanager.googleapis.com --project=$P

echo "== Pre-requisitos"
existe gcloud compute networks describe default --project=$P || { echo "PARE: a rede default nao existe neste projeto"; exit 1; }
N=$(gcloud projects describe $P --format='value(projectNumber)')
SA="$N-compute@developer.gserviceaccount.com"
PAPEIS=$(gcloud projects get-iam-policy $P --flatten='bindings[].members' \
  --filter="bindings.members:serviceAccount:$SA" --format='value(bindings.role)')
grep -qx roles/editor <<<"$PAPEIS" || { echo "PARE: a SA $SA nao tem roles/editor. Papeis: ${PAPEIS:-nenhum}"; exit 1; }

echo "== Firewall: porta 80 so para a VM da aplicacao"
existe gcloud compute firewall-rules describe allow-http --project=$P || \
  gcloud compute firewall-rules create allow-http --project=$P --network=default --allow=tcp:80 \
    --source-ranges=0.0.0.0/0 --target-tags=http-server

echo "== app-01-vm (Lift and Shift)"
: "${URL_DO_SITE:?defina: export URL_DO_SITE=https://.../site.zip (zip com index.html na raiz)}"
cat > /tmp/app-01-startup.sh <<S
#!/bin/bash
set -e
[ -f /var/www/html/index.html.bkp ] && exit 0
apt-get update && apt-get install -y apache2 unzip curl
cd /var/www/html
curl -f -o site.zip "$URL_DO_SITE"
mv index.html index.html.bkp
unzip -o site.zip
find . -type d -exec chmod 755 {} + ; find . -type f -exec chmod 644 {} +
S
existe gcloud compute instances describe app-01-vm --project=$P --zone=$Z || \
  gcloud compute instances create app-01-vm --project=$P --zone=$Z --machine-type=e2-small \
    --network=default --tags=http-server --image-family=ubuntu-2204-lts --image-project=ubuntu-os-cloud \
    --boot-disk-size=10GB --boot-disk-type=pd-standard --metadata-from-file=startup-script=/tmp/app-01-startup.sh

echo "== tcb-vm (maquina de migracao)"
existe gcloud compute instances describe tcb-vm --project=$P --zone=$Z || \
  gcloud compute instances create tcb-vm --project=$P --zone=$Z --machine-type=e2-medium \
    --network=default --scopes=cloud-platform --image-family=ubuntu-2204-lts --image-project=ubuntu-os-cloud \
    --boot-disk-size=50GB --boot-disk-type=pd-standard

echo "== Cluster GKE (alguns minutos)"
existe gcloud container clusters describe app-01-cluster --project=$P --zone=$Z || \
  gcloud container clusters create app-01-cluster --project=$P --zone=$Z --machine-type=e2-standard-2 \
    --release-channel=stable --image-type=ubuntu_containerd --num-nodes=1 --disk-type=pd-standard --disk-size=50 \
    --logging=SYSTEM --monitoring=SYSTEM --network=default --subnetwork=default

gcloud compute instances list --project=$P
echo "Aplicacao na VM: http://$(gcloud compute instances describe app-01-vm --project=$P --zone=$Z --format='value(networkInterfaces[0].accessConfigs[0].natIP)')"
echo "OK passo 1"
