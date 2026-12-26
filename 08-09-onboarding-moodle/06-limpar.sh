#!/usr/bin/env bash
# Apaga TUDO desta pasta: Moodle, funcao, segredo, contas de servico e buckets.
set -uo pipefail
cd "$(dirname "$0")" || exit 1; . ./comum.sh
SAM=moodle@$P.iam.gserviceaccount.com; FALHAS=()
echo "Vai apagar em definitivo do projeto $P:"
echo " - Moodle: deployment moodle-1 (VM, disco com todos os dados, firewall) e o IP moodle-ip"
echo " - funcao $FN, segredo $SEG, contas de servico onboarding-fn e moodle"
echo " - buckets $FRONT e $BKT, e os de build/deploy criados pelo Google"
echo " - repositorio de imagens cloud-run-source-deploy"
read -rp "Confirma? (digite sim) " X; [ "$X" = sim ] || { echo cancelado; exit 1; }
passo() { local n=$1; shift; echo "== $n"; "$@" || { echo "AVISO: falhou: $n"; FALHAS+=("$n"); }; }
some() { existe "$@"; }

some g run services describe $FN --region=$R && passo "funcao" g run services delete $FN --region=$R --quiet
some g secrets describe $SEG && passo "segredo" g secrets delete $SEG --quiet
some g artifacts repositories describe cloud-run-source-deploy --location=$R && \
  passo "imagens" g artifacts repositories delete cloud-run-source-deploy --location=$R --quiet

# O deployment usa a conta "moodle" para apagar os recursos: ela sai so depois
DEPL=$(g infra-manager deployments list --location=$R --format='value(name.basename())' 2>/dev/null | grep moodle-1 | head -1)
[ -n "$DEPL" ] && passo "deployment $DEPL (alguns minutos)" g infra-manager deployments delete "$DEPL" --location=$R --delete-policy=delete --quiet
if some g compute instances describe moodle-1-vm --zone=us-central1-c; then
  echo "A VM ainda existe; apagando direto"
  passo "VM" g compute instances delete moodle-1-vm --zone=us-central1-c --delete-disks=all --quiet
fi
some g compute firewall-rules describe moodle-1-tcp-80 && passo "firewall" g compute firewall-rules delete moodle-1-tcp-80 --quiet
some g compute addresses describe moodle-ip --region=$R && passo "IP" g compute addresses delete moodle-ip --region=$R --quiet

for B in $FRONT $BKT run-sources-$P-$R ${P}_cloudbuild; do
  some g storage buckets describe gs://$B && passo "bucket $B" g storage rm --recursive gs://$B --quiet
done

N=$(g projects describe $P --format='value(projectNumber)')
tira() { g projects remove-iam-policy-binding $P --member="serviceAccount:$1" --role="$2" --condition=None --format=none >/dev/null 2>&1; }
for r in config.agent compute.admin iam.serviceAccountUser; do tira $SAM roles/$r; done
tira $N-compute@developer.gserviceaccount.com roles/run.builder
for c in $SA $SAM; do some g iam service-accounts describe $c && passo "conta $c" g iam service-accounts delete $c --quiet; done

echo; echo "== Conferencia (o esperado e tudo vazio)"
for r in instances disks forwarding-rules addresses; do echo "-- $r"; g compute $r list; done
echo "-- Cloud Run"; g run services list
echo "-- segredos"; g secrets list
echo "-- deployments"; g infra-manager deployments list --location=$R
echo "-- repositorios"; g artifacts repositories list
echo "-- Cloud SQL"; g sql instances list
echo "-- buckets"; g storage buckets list --format='value(name)'
[ ${#FALHAS[@]} -eq 0 ] && echo "OK limpeza" || printf 'PARE: falhou: %s\n' "${FALHAS[@]}"
