#!/usr/bin/env bash
# Parte 2, na estacao: banco da VM aus-db01 -> Cloud SQL, e aplicacao no GKE.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
IP=$(sql_campo 'ipAddresses[0].ipAddress'); echo "Cloud SQL: IP privado $IP, zona $(sql_campo gceZone)"
[ -s "$SENHA" ] || (umask 077; openssl rand -hex 16 > "$SENHA")
echo "== 1. Banco e usuario no Cloud SQL"
existe g sql databases describe clinic --instance=$SQL || g sql databases create clinic --instance=$SQL --charset=utf8mb4
if g sql users list --instance=$SQL --format='value(name)' | grep -x app >/dev/null; then
  g sql users set-password app --host=% --instance=$SQL --password="$(cat "$SENHA")"
else g sql users create app --host=% --instance=$SQL --password="$(cat "$SENHA")"; fi
echo "== 2. Origem: VM aus-db01"
g compute instances start aus-db01 --zone=$ZA
for _ in $(seq 15); do s aus-db01 'sudo mysqladmin ping' >/dev/null 2>&1 && break; sleep 10; done
CONTA="sudo mysql -N -e 'SELECT COUNT(*) FROM clinic.patient'"
N=$(s aus-db01 "$CONTA" | tr -dc 0-9); echo "Pacientes na VM: $N"
if [ -s material/carga.sql ] && [ "$N" -lt 12 ]; then   # carga opcional de registros ficticios
  s aus-db01 'sudo mysql' < material/carga.sql
  N=$(s aus-db01 "$CONTA" | tr -dc 0-9); echo "Pacientes na VM depois da carga: $N"
fi
echo "== 3. Exporta da VM e importa no Cloud SQL"
D=$(s aus-db01 "read -r MYSQL_PWD; export MYSQL_PWD; set -o pipefail
  sudo -n env -u MYSQL_PWD mysqldump --single-transaction --set-gtid-purged=OFF --no-tablespaces clinic </dev/null | mysql -h $IP -u app --ssl-mode=REQUIRED clinic &&
  mysql -N -h $IP -u app --ssl-mode=REQUIRED -e 'SELECT COUNT(*) FROM clinic.patient' </dev/null" < "$SENHA" | tail -1 | tr -dc 0-9)
echo "Pacientes no Cloud SQL: $D"; [ "$N" = "$D" ] || { echo "PARE: as contagens nao batem"; exit 1; }
echo "== 4. Aplicacao no GKE"
g container clusters get-credentials $CL --zone=$ZA
T=$(mktemp -d); sql_campo 'serverCaCert.cert' > "$T/server-ca.pem"; grep -q 'BEGIN CERT' "$T/server-ca.pem" || { echo "PARE: sem o certificado do Cloud SQL"; exit 1; }
kubectl create configmap db-ca --from-file="$T/server-ca.pem" --dry-run=client -o yaml | kubectl apply -f -
kubectl create secret generic db-app --from-literal=password="$(cat "$SENHA")" --dry-run=client -o yaml | kubectl apply -f -
sed -e "s|__IMG__|$IMG|" -e "s|__IP__|$IP|" tcb-clinic.yaml | kubectl apply -f -
kubectl rollout status deployment/tcb-clinic --timeout=300s
for _ in $(seq 40); do LB=$(kubectl get svc tcb-clinic -o jsonpath='{.status.loadBalancer.ingress[0].ip}'); [ -n "$LB" ] && break; sleep 5; done
for _ in $(seq 30); do C=$(curl -s -m 8 -o /dev/null -w '%{http_code}' "http://$LB" || true); [ "$C" = 200 ] && break; sleep 5; done
kubectl get deployments,pods,services
[ "$C" = 200 ] || { echo "PARE: a aplicacao respondeu $C"; kubectl logs deployment/tcb-clinic --tail=20; exit 1; }
echo "Aplicacao: http://$LB"; echo "OK parte 2"
