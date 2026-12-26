P=${PROJETO:?defina: export PROJETO=id-do-projeto}; R=us-central1
FN=moodleusercreate; SEG=moodle-token; SAN=onboarding-fn; SA=$SAN@$P.iam.gserviceaccount.com
FRONT=$P-onboarding; BKT=$P-moodle; DEP=moodle-1; IPNOME=moodle-ip
URLB=https://storage.googleapis.com/$BKT
g() { gcloud --project=$P "$@"; }
existe() { "$@" >/dev/null 2>&1; }
para() { echo "PARE: $*"; exit 1; }
moodle_ip() { g compute addresses describe moodle-ip --region=$R --format='value(address)'; }
fn_url() { g run services describe $FN --region=$R --format='value(status.url)'; }
# tenta ate 6 vezes: conta de servico nova demora a valer
insiste() { local i; for i in 1 2 3 4 5 6; do "$@" && return 0; echo "aguardando o IAM ($i)..."; sleep 15; done; return 1; }
