#!/usr/bin/env bash
# Parte 1, na estacao: rede privada, Cloud SQL em alta disponibilidade, GKE e imagem. COBRA POR HORA.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
APP=../05-migracao-snapshots/material/app.zip
[ -s $APP ] || { echo "PARE: falta $APP"; exit 1; }
for C in kubectl gke-gcloud-auth-plugin; do command -v $C >/dev/null || { echo "PARE: falta $C. Rode: sudo apt-get install -y kubectl google-cloud-cli-gke-gcloud-auth-plugin"; exit 1; }; done
mkdir -p ~/.kube ~/.gcp-lab-keys; chmod 700 ~/.gcp-lab-keys; L=$(mktemp -d)
echo "== 1. APIs"
g services enable compute.googleapis.com container.googleapis.com artifactregistry.googleapis.com cloudbuild.googleapis.com \
  sqladmin.googleapis.com servicenetworking.googleapis.com
echo "== 2. Conexao privada da rede com o Cloud SQL"
existe g compute addresses describe $FAIXA --global || \
  g compute addresses create $FAIXA --global --purpose=VPC_PEERING --prefix-length=20 --network=default
if ! g services vpc-peerings list --network=default --format='value(reservedPeeringRanges)' 2>/dev/null | grep -q $FAIXA; then
  for T in 1 2 3; do
    g services vpc-peerings connect --service=servicenetworking.googleapis.com --ranges=$FAIXA --network=default && break
    [ $T = 3 ] && { echo "PARE: a conexao privada falhou"; exit 1; }
    echo "API ainda propagando, nova tentativa em 60 s"; sleep 60
  done
fi
echo "== 3. Cloud SQL e GKE em paralelo (10 a 15 minutos, sem escrever na tela)"
( existe g sql instances describe $SQL || \
  g sql instances create $SQL --database-version=MYSQL_8_4 --edition=enterprise --tier=db-g1-small \
    --availability-type=regional --zone=$ZA --secondary-zone=$ZB \
    --storage-size=10GB --storage-type=SSD --no-storage-auto-increase --backup-start-time=17:00 --enable-bin-log \
    --network=projects/$P/global/networks/default --no-assign-ip --ssl-mode=ENCRYPTED_ONLY --no-deletion-protection --timeout=unlimited
) >"$L/sql.log" 2>&1 & PS=$!
( existe g container clusters describe $CL --zone=$ZA || \
  g container clusters create $CL --zone=$ZA --machine-type=e2-standard-2 --num-nodes=1 --release-channel=stable \
    --disk-type=pd-standard --disk-size=50 --logging=SYSTEM --monitoring=SYSTEM --network=default --subnetwork=default
) >"$L/gke.log" 2>&1 & PG=$!
echo "== 4. Imagem da aplicacao"
existe g artifacts repositories describe aus-repo --location=$R || \
  g artifacts repositories create aus-repo --location=$R --repository-format=docker --description="Docker repository"
if ! existe g artifacts docker images describe $IMG; then
  T=$(mktemp -d); unzip -q $APP -d "$T"; SRC=$(dirname "$(find "$T" -name package.json -not -path '*/__MACOSX/*' | sed -n 1p)")
  bash base/adaptar.sh "$SRC"
  for N in 1 2 3; do g builds submit "$SRC" --tag=$IMG --quiet > "$L/build.log" 2>&1 && break
    [ $N = 3 ] && { tail -30 "$L/build.log"; echo "PARE: o build falhou"; exit 1; }; echo "nova tentativa em 60 s"; sleep 60; done
fi
echo "imagem pronta; aguardando Cloud SQL e GKE"
OK=1; wait $PG || { OK=0; echo "--- erro no GKE"; grep ERROR "$L/gke.log" || tail -20 "$L/gke.log"; }; wait $PS || { OK=0; echo "--- erro no Cloud SQL"; grep ERROR "$L/sql.log" || tail -20 "$L/sql.log"; }
[ $OK = 1 ] || { echo "PARE: veja o erro acima"; exit 1; }
g sql instances list; g container clusters list
echo "OK parte 1"
