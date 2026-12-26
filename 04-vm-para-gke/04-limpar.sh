#!/usr/bin/env bash
# Limpeza, na estacao.
set -uo pipefail
P=${PROJETO:?defina: export PROJETO=id-do-projeto}; Z=us-west1-a; R=us-west1
read -r -p "Apagar cluster app-01-cluster, VMs app-01-vm e tcb-vm, repositorio linux-system-repo e regra allow-http? (digite sim) " X
[ "$X" = sim ] || exit 1
echo "== LoadBalancer (antes do cluster, para nao ficar orfao)"
gcloud compute ssh tcb-vm --project=$P --zone=$Z --command='kubectl delete service talent-management-portal --ignore-not-found'
gcloud container clusters delete app-01-cluster --project=$P --zone=$Z --quiet
gcloud compute instances delete app-01-vm tcb-vm --project=$P --zone=$Z --quiet
gcloud artifacts repositories delete linux-system-repo --project=$P --location=$R --quiet
gcloud compute firewall-rules delete allow-http --project=$P --quiet
echo "== Conferencia: tudo abaixo deve vir vazio"
gcloud container clusters list --project=$P
gcloud compute instances list --project=$P
gcloud compute disks list --project=$P
gcloud compute forwarding-rules list --project=$P
gcloud compute target-pools list --project=$P
gcloud compute addresses list --project=$P
gcloud artifacts repositories list --project=$P
