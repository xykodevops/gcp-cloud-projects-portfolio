#!/usr/bin/env bash
# Lista o que ainda existe nos projetos. SO LE: nao cria, nao apaga e nao ativa API.
# Uso: bash conferir-sobras.sh PROJETO [outro-projeto ...]
set -uo pipefail
[ $# -gt 0 ] || { echo "uso: bash conferir-sobras.sh PROJETO [outro-projeto ...]"; exit 1; }
export CLOUDSDK_CORE_DISABLE_PROMPTS=1
ERR=$(mktemp); trap 'rm -f "$ERR"' EXIT

ver() { # api, titulo, comando...
  local api=$1 t=$2 out; shift 2
  [ "$api" = sempre ] || grep -qx "$api.googleapis.com" <<<"$APIS" || return 0   # API desligada: nao ha o que listar
  if out=$(gcloud --project="$P" "$@" 2>"$ERR"); then
    [ -z "$out" ] && return 0
    ACHOU=$((ACHOU + $(wc -l <<<"$out"))); printf '  %s:\n' "$t"; sed 's/^/      /' <<<"$out"
  else FALHOU=$((FALHOU + 1)); printf '  NAO CONFERIDO %s: %s\n' "$t" "$(grep -v '^$' "$ERR" | head -1 | cut -c1-160)"; fi
}
N='--format=value(name)'; Q='--format=value(name.basename())'
L='--format=csv[no-heading,separator=" | "](name,zone.basename(),region.basename(),status)'

for P in "$@"; do
  echo; echo "################ $P"; ACHOU=0; FALHOU=0
  if ! APIS=$(gcloud --project="$P" services list --enabled --format='value(config.name)' 2>"$ERR"); then
    echo "  SEM ACESSO: $(grep -v '^$' "$ERR" | head -1 | cut -c1-200)"; continue; fi

  echo "== Pode cobrar"
  ver compute "VMs"                    compute instances list "$L"
  ver compute "Discos"                 compute disks list "$L"
  ver compute "Snapshots"              compute snapshots list "$N"
  ver compute "Imagens proprias"       compute images list --no-standard-images "$N"
  ver compute "IPs reservados"         compute addresses list '--format=csv[no-heading,separator=" | "](name,address,status,purpose)'
  ver compute "Load balancers"         compute forwarding-rules list "$N"
  ver compute "Tuneis VPN"             compute vpn-tunnels list "$N"
  ver compute "Gateways VPN"           compute vpn-gateways list "$N"
  ver compute "Cloud Routers"          compute routers list "$N"
  ver container "Clusters GKE"         container clusters list "$N"
  ver sqladmin "Cloud SQL"             sql instances list "$N"
  ver run "Cloud Run"                  run services list '--format=value(metadata.name)'
  ver run "Cloud Run jobs"             run jobs list '--format=value(metadata.name)'
  ver cloudfunctions "Funcoes"         functions list "$Q"
  ver artifactregistry "Repositorios de imagens" artifacts repositories list "$Q"
  ver secretmanager "Segredos"         secrets list "$Q"
  ver sempre "Buckets"                storage buckets list "$N"
  ver config "Deployments Marketplace" infra-manager deployments list --location=us-central1 "$Q"

  echo "== Nao cobra (so organizacao e seguranca)"
  ver compute "Partes de load balancer"  compute backend-services list "$N"
  ver compute "URL maps"               compute url-maps list "$N"
  ver compute "NEGs"                   compute network-endpoint-groups list "$N"
  ver compute "Instance templates"     compute instance-templates list "$N"
  ver compute "Instance groups"        compute instance-groups list "$N"
  ver compute "Redes alem da default"  compute networks list --filter='name!=default' "$N"
  ver compute "Firewall alem do padrao" compute firewall-rules list --filter='NOT name:default-allow-*' "$N"
  ver compute "Peerings"               compute networks peerings list '--format=value(peerings[].name)'
  ver iam "Contas de servico"          iam service-accounts list '--format=value(email)'
  if grep -qx iam.googleapis.com <<<"$APIS"; then
    for c in $(gcloud --project="$P" iam service-accounts list --format='value(email)' 2>/dev/null); do
      ver iam "CHAVE de $c" iam service-accounts keys list --iam-account="$c" --managed-by=user '--format=value(name.basename())'
    done
  fi
  echo "== $P: $ACHOU itens listados, $FALHOU nao conferidos"
done
