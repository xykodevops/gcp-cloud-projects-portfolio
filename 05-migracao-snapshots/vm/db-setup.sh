#!/usr/bin/env bash
# Roda DENTRO da usa-database-01: MySQL 8.4 LTS + banco clinic + usuario app.
set -euo pipefail
read -r DB_PASS   # senha do usuario app, pela entrada padrao
export DEBIAN_FRONTEND=noninteractive
cd /tmp
if [ ! -x /usr/sbin/mysqld ]; then
  sudo apt-get update -q
  sudo -E apt-get install -y -q wget gnupg lsb-release
  F=mysql-apt-config_0.8.40-1_all.deb
  wget -qO $F https://repo.mysql.com/$F
  echo "981ff0a16aab27a0cd97f4c4ee49e9fd  $F" | md5sum -c -
  sudo -E apt-get install -y -q ./$F
  K=$(sed -n 's/.*signed-by=\([^] ]*\).*/\1/p' /etc/apt/sources.list.d/mysql.list | sed -n 1p)
  [ -n "$K" ] || K=$(find /usr/share/keyrings /etc/apt/trusted.gpg.d -name '*mysql*.gpg' | sed -n 1p)
  [ -s "$K" ] || { echo "PARE: chave do repositorio MySQL nao encontrada"; exit 1; }
  # Fixa a serie 8.4 LTS (o padrao do pacote mudou para uma serie mais nova)
  echo "deb [signed-by=$K] https://repo.mysql.com/apt/debian bookworm mysql-8.4-lts" | sudo tee /etc/apt/sources.list.d/mysql.list
  sudo apt-get update -q
  sudo -E apt-get install -y -q mysql-server
fi
sudo systemctl enable --now mysql
if ! sudo mysql -e 'USE clinic' 2>/dev/null; then
  sudo mysql < ~/esquema.sql
fi
sudo mysql -e "CREATE USER IF NOT EXISTS app@'%' IDENTIFIED BY '$DB_PASS'; GRANT ALL PRIVILEGES ON clinic.* TO app@'%';"
/usr/sbin/mysqld --version; sudo mysql -e 'SHOW TABLES FROM clinic; SELECT COUNT(*) AS pacientes FROM clinic.patient;'
echo "OK banco"
