P=${PROJETO:?defina: export PROJETO=id-do-projeto}; ZU=us-west1-b; ZA=australia-southeast1-a
SENHA=$HOME/.gcp-lab-keys/clinic-db.txt
existe() { "$@" >/dev/null 2>&1; }
s() { gcloud compute ssh "$1" --project=$P --zone="$2" --quiet --command="$3" -- -o ServerAliveInterval=20 -o ServerAliveCountMax=9; }
espera_ssh() { for _ in $(seq 12); do s "$1" "$2" true >/dev/null 2>&1 && return; sleep 10; done; echo "PARE: sem SSH em $1"; exit 1; }
ip() { gcloud compute instances describe "$1" --project=$P --zone="$2" --format="value($3)"; }
PRIV='networkInterfaces[0].networkIP'; PUB='networkInterfaces[0].accessConfigs[0].natIP'
abre_app() { for _ in $(seq 12); do [ "$(curl -s -m 8 -o /dev/null -w '%{http_code}' "http://$1:3000")" = 200 ] && { echo "Aplicacao: http://$1:3000"; return; }; sleep 10; done; echo "ATENCAO: http://$1:3000 ainda nao respondeu 200"; }
