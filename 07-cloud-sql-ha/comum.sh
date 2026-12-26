P=${PROJETO:?defina: export PROJETO=id-do-projeto}; R=australia-southeast1; ZA=$R-a; ZB=$R-b
SQL=tcb-gcp-aus-db01; CL=aus-cluster; FAIXA=google-managed-services-default
IMG=$R-docker.pkg.dev/$P/aus-repo/tcb-clinic-app:v1
SENHA=$HOME/.gcp-lab-keys/cloudsql-app.txt
export KUBECONFIG=$HOME/.kube/clinic-lab   # nao mexe no seu ~/.kube/config
g() { gcloud --project=$P "$@"; }
existe() { "$@" >/dev/null 2>&1; }
s() { g compute ssh "$1" --zone=$ZA --quiet --command="$2" -- -o ServerAliveInterval=20 -o ServerAliveCountMax=9; }
sql_campo() { g sql instances describe $SQL --format="value($1)"; }
