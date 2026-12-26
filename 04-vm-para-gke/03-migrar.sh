#!/usr/bin/env bash
# Passo 3 (DENTRO da tcb-vm): copia a VM, gera os artefatos e publica no GKE.
set -euo pipefail
trap 'echo "FALHOU na linha $LINENO"' ERR
[ "$(hostname)" = tcb-vm ] || { echo "Rode dentro da tcb-vm"; exit 1; }
P=${PROJETO:-$(gcloud config get project)}; Z=us-west1-a; R=us-west1; REPO=linux-system-repo
cd ~; gcloud config set project $P --quiet

echo "== 1. Acesso SSH a app-01-vm"
mkdir -p ~/.ssh; [ -f ~/.ssh/google_compute_engine ] || ssh-keygen -q -t rsa -N '' -f ~/.ssh/google_compute_engine
gcloud compute ssh app-01-vm --project=$P --zone=$Z --quiet --command='curl -fsS -o /dev/null localhost && echo Apache respondendo'

if [ ! -f .copia-ok ]; then
  echo "== 2. Copia do sistema de arquivos"
  ./m2c copy default-filters > filters-padrao.txt
  grep -vE '^- /var/log/\*[[:space:]]*$' filters-padrao.txt > filters.txt
  if cmp -s filters-padrao.txt filters.txt; then echo "PARE: linha '- /var/log/*' nao encontrada"; cat filters-padrao.txt; exit 1; fi
  rm -rf app-01-vm-filesystem
  ./m2c copy gcloud --project $P --zone $Z --vm-name app-01-vm --output app-01-vm-filesystem --filters filters.txt
  touch .copia-ok
fi

echo "== 3. Analise e artefatos"
rm -rf analysis-output migration-artifacts
./m2c analyze --source app-01-vm-filesystem --plugin linux-vm-container --output analysis-output
./m2c generate --input analysis-output --output migration-artifacts
ls -lh migration-artifacts

echo "== 4. Servico LoadBalancer"
cd migration-artifacts
grep -q 'app: linux-system' deployment_spec.yaml || { echo "PARE: rotulo diferente do esperado"; cat deployment_spec.yaml; exit 1; }
cat >> deployment_spec.yaml <<'Y'

---
apiVersion: v1
kind: Service
metadata:
  name: talent-management-portal
spec:
  selector:
    app: linux-system
  ports:
    - protocol: TCP
      port: 80
      targetPort: 80
  type: LoadBalancer
Y

echo "== 5. Artifact Registry e deploy (demora)"
gcloud artifacts repositories describe $REPO --project=$P --location=$R >/dev/null 2>&1 || \
  gcloud artifacts repositories create $REPO --project=$P --repository-format=docker --location=$R --description="Docker repository"
gcloud auth configure-docker $R-docker.pkg.dev --quiet
gcloud container clusters get-credentials app-01-cluster --zone=$Z --project=$P
skaffold run -d $R-docker.pkg.dev/$P/$REPO

echo "== 6. IP do LoadBalancer"
for _ in $(seq 30); do
  IP=$(kubectl get service talent-management-portal -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
  [ -n "$IP" ] && break; sleep 10
done
kubectl get deployments,pods,services
[ -n "$IP" ] && echo "Aplicacao no GKE: http://$IP"
echo "OK passo 3"
