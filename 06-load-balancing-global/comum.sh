P=${PROJETO:?defina: export PROJETO=id-do-projeto}
RF=europe-north1; RU=us-central1
existe() { "$@" >/dev/null 2>&1; }
g() { gcloud --project=$P "$@"; }
lb_ip() { g compute addresses describe site-global-ip --global --format='value(address)'; }
