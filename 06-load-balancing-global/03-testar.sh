#!/usr/bin/env bash
# Teste, na estacao: abre o navegador saindo por Paris ou por Oregon, sem extensao de VPN.
# Uso: bash 03-testar.sh paris   |   bash 03-testar.sh oregon
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
case "${1:-}" in
  paris)  Z=europe-west9-a; PORTA=1081;;
  oregon) Z=us-west1-b;     PORTA=1082;;
  *) echo "uso: bash 03-testar.sh paris|oregon"; exit 1;;
esac
VM=cliente-$1; IP=$(lb_ip)
existe g compute instances describe $VM --zone=$Z || \
  g compute instances create $VM --zone=$Z --machine-type=e2-micro --network=default --image-family=debian-12 --image-project=debian-cloud
for _ in $(seq 12); do g compute ssh $VM --zone=$Z --quiet --command=true >/dev/null 2>&1 && break; sleep 10; done
echo "== Versao do site que o LB entrega para $1"
# As duas versoes do site diferem pela imagem da bandeira no rodape
case "$(g compute ssh $VM --zone=$Z --quiet --command="curl -s -m 20 http://$IP")" in
  *flag-finland*) echo "FINLANDIA (europe-north1)";;
  *flag-us*)      echo "EUA (us-central1)";;
  *)              echo "ATENCAO: resposta inesperada";;
esac
echo "== Tunel e navegador"
porta() { (exec 3<>/dev/tcp/127.0.0.1/$PORTA) 2>/dev/null; }
if ! porta; then
  g compute ssh $VM --zone=$Z --quiet -- -f -N -D 127.0.0.1:$PORTA -o ExitOnForwardFailure=yes -o ServerAliveInterval=20
fi
for _ in 1 2 3 4 5; do porta && break; sleep 1; done
porta || { echo "PARE: o tunel nao abriu na porta $PORTA"; exit 1; }
echo "Pais de saida: $(curl -s -m 15 --socks5-hostname 127.0.0.1:$PORTA https://ipinfo.io/country)"
NAV=$(command -v google-chrome || command -v brave-browser || command -v chromium) || { echo "PARE: navegador nao encontrado"; exit 1; }
"$NAV" --user-data-dir=/tmp/navegador-$1 --no-first-run --proxy-server="socks5://127.0.0.1:$PORTA" "http://$IP" https://ipinfo.io/json >/dev/null 2>&1 &
echo "Aberto. A segunda aba mostra de onde a conexao sai. OK teste $1"
