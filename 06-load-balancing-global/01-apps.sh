#!/usr/bin/env bash
# Parte 1, na estacao: o mesmo site Flask no Cloud Run, Finlandia e EUA.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
for Z in finland usa; do [ -s material/site-$Z.zip ] || { echo "PARE: falta material/site-$Z.zip"; exit 1; }; done
g services enable compute.googleapis.com artifactregistry.googleapis.com cloudbuild.googleapis.com run.googleapis.com
T=$(mktemp -d)
sobe() { # nome, regiao
  local N=$1 R=$2 APP=site-$1 IMG
  IMG=$R-docker.pkg.dev/$P/$N-repo/$APP
  echo "== $APP em $R"
  existe g artifacts repositories describe $N-repo --location=$R || \
    g artifacts repositories create $N-repo --location=$R --repository-format=docker --description="Docker repository"
  unzip -q -o material/site-$N.zip -d "$T/$N"
  local SRC; SRC=$(dirname "$(find "$T/$N" -name Dockerfile -not -path '*/__MACOSX/*' | sed -n 1p)")
  cp base/Dockerfile base/requirements.txt "$SRC/"; find "$SRC" -name .DS_Store -delete
  g builds submit "$SRC" --tag="$IMG"
  # so aceita trafego vindo do Load Balancer; no maximo 2 instancias
  g run deploy $APP --image="$IMG" --region=$R --port=5000 --allow-unauthenticated \
    --ingress=internal-and-cloud-load-balancing --max-instances=2
}
sobe finland $RF
sobe usa $RU
g run services list
echo "OK parte 1"
