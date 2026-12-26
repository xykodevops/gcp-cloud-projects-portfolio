#!/usr/bin/env bash
# Prepara o app Node.js de 05-migracao-snapshots para o GKE + Cloud SQL: TLS e pool, que reconecta depois do failover.
# Uso: adaptar.sh PASTA-DO-APP
set -euo pipefail
B=$(cd "$(dirname "$0")" && pwd); cd "$1"
rm -f package-lock.json; find . -name .DS_Store -delete
cp "$B/Dockerfile" "$B/package.json" .
sed -i -e "s/}, 'single'));/}, 'pool'));/" \
  -e "s|^\( *\)host: process.env.DB_HOST.*|&\n\1ssl: process.env.DB_CA ? { ca: require('fs').readFileSync(process.env.DB_CA) } : undefined,\n\1connectTimeout: 5000,|" src/index.js
for T in "require('mysql2')" "'pool'" "DB_CA"; do grep -qF "$T" src/index.js || { echo "PARE: ajuste '$T' nao entrou no index.js"; exit 1; }; done
