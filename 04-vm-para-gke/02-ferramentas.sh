#!/usr/bin/env bash
# Passo 2 (DENTRO da tcb-vm): gcloud, kubectl, Docker, Skaffold e m2c.
set -euo pipefail
[ "$(hostname)" = tcb-vm ] || { echo "Rode dentro da tcb-vm"; exit 1; }
export DEBIAN_FRONTEND=noninteractive
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | sudo gpg --yes --dearmor -o /usr/share/keyrings/cloud.google.gpg
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | \
  sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list >/dev/null
sudo apt-get update -q
sudo -E apt-get install -y -q google-cloud-cli google-cloud-cli-gke-gcloud-auth-plugin kubectl docker.io rsync
sudo usermod -aG docker "$USER"
cd ~
curl -fsSLo skaffold https://storage.googleapis.com/skaffold/releases/latest/skaffold-linux-amd64
sudo install skaffold /usr/local/bin/ && rm skaffold
V=$(curl -fsS https://m2c-cli-release.storage.googleapis.com/latest)
curl -fsSLo m2c "https://m2c-cli-release.storage.googleapis.com/$V/linux/amd64/m2c" && chmod +x m2c
echo "== Versoes"; gcloud version | head -1; skaffold version; ./m2c version; docker --version
echo "OK passo 2"
