#!/usr/bin/env bash
# Roda DENTRO da usa-application-01. Uso: app-setup.sh IP-PRIVADO-DO-BANCO (senha do banco pela entrada padrao)
set -euo pipefail
DB=$1; read -r DB_PASS; export DEBIAN_FRONTEND=noninteractive
Z=~/app.zip
command -v node >/dev/null || { curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash -; sudo -E apt-get install -y -q nodejs unzip; }
rm -rf /tmp/clinic && mkdir /tmp/clinic && unzip -q "$Z" -d /tmp/clinic -x '__MACOSX/*'
SRC=$(dirname "$(find /tmp/clinic -name package.json -not -path '*/node_modules/*' | head -1)")
grep -q 'process.env.DB_HOST' "$SRC/src/index.js" || { echo "PARE: index.js nao le DB_HOST do ambiente"; exit 1; }
[ -s ~/db-ca.pem ] || { echo "PARE: falta ~/db-ca.pem"; exit 1; }
# mysql2 atual recusa login sem TLS: conexao cifrada, validada pela CA do proprio MySQL
sed -i "s|^\( *\)host: process.env.DB_HOST.*|&\n\1ssl: process.env.DB_CA ? { ca: require('fs').readFileSync(process.env.DB_CA) } : undefined,|" "$SRC/src/index.js"
grep -q 'process.env.DB_CA' "$SRC/src/index.js" || { echo "PARE: nao consegui ajustar o index.js"; exit 1; }
sudo systemctl stop clinic 2>/dev/null || true
sudo rm -rf /opt/clinic && sudo cp -r "$SRC" /opt/clinic && sudo chown -R "$USER" /opt/clinic
cd /opt/clinic && npm install --no-fund
cp ~/db-ca.pem /opt/clinic/db-ca.pem
printf 'DB_HOST=%s\nDB_CA=/opt/clinic/db-ca.pem\nDB_PASSWORD=%s\n' "$DB" "$DB_PASS" | sudo install -m 600 /dev/stdin /etc/clinic.env
sudo tee /etc/systemd/system/clinic.service >/dev/null <<U
[Unit]
Description=Clinic app (Node.js)
After=network-online.target
Wants=network-online.target
[Service]
User=$USER
WorkingDirectory=/opt/clinic
EnvironmentFile=/etc/clinic.env
ExecStart=/usr/bin/node src/index.js
Restart=always
RestartSec=5
[Install]
WantedBy=multi-user.target
U
sudo systemctl daemon-reload && sudo systemctl enable clinic && sudo systemctl restart clinic
sleep 6
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' localhost:3000 || { sudo journalctl -u clinic -n 30 --no-pager; exit 1; }
sudo journalctl -u clinic -n 6 --no-pager
echo "OK aplicacao"
