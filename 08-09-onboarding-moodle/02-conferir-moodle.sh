#!/usr/bin/env bash
# Parte 2: roda DEPOIS do deploy no Marketplace. Fixa o IP e confere o site.
# O Moodle grava o IP na instalacao; se o IP mudar, o site quebra.
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
L=$(g compute instances list --filter="name~^$DEP AND status=RUNNING" --format="csv[no-heading](name,zone.basename(),machineType.basename())" | head -1)
[ -n "$L" ] || para "nenhuma VM $DEP ligada; espere o deploy terminar"
IFS=, read -r VM ZV TIPO <<<"$L"; RV=${ZV%-*}
IP=$(g compute instances describe "$VM" --zone="$ZV" --format="value(networkInterfaces[0].accessConfigs[0].natIP)")
[ -n "$IP" ] || para "a VM $VM nao tem IP externo"
echo "VM $VM  zona $ZV  tipo $TIPO  IP $IP"
[ "$TIPO" = e2-medium ] || echo "AVISO: tipo diferente de e2-medium; o custo muda"
existe g compute addresses describe $IPNOME --region="$RV" || \
  g compute addresses create $IPNOME --addresses="$IP" --region="$RV"
g compute addresses list --format="table(name,address,status,region.basename())"
echo "== Site"
for i in $(seq 1 20); do
  C=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://$IP/" || true)
  [ "$C" = 200 ] || [ "$C" = 303 ] && break
  echo "tentativa $i: HTTP $C"; sleep 15
done
{ [ "$C" = 200 ] || [ "$C" = 303 ]; } || para "o site nao respondeu; cole esta saida"
echo "Moodle: http://$IP/  (HTTP $C)"
echo "Video:  $URLB/intro.mp4"
echo "PDF:    $URLB/guia.pdf"
echo "OK parte 2"
