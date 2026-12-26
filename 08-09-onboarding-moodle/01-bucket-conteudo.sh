#!/usr/bin/env bash
# Parte 1: APIs + bucket publico com o video e o PDF do curso (o logo fica privado).
set -euo pipefail
cd "$(dirname "$0")"; . ./comum.sh
A=arquivos; mkdir -p $A

# Aceita o zip ou o mp4, com qualquer nome de download
if ! ls $A/*.mp4 >/dev/null 2>&1; then
  Z1=$(ls $A/*.zip 2>/dev/null | head -1 || true)
  [ -n "$Z1" ] || para "falta o video (.mp4 ou .zip) em arquivos/"
  python3 - "$Z1" $A/intro.mp4 <<'PY'
import sys, zipfile, shutil
z = zipfile.ZipFile(sys.argv[1])
n = [i for i in z.namelist() if i.lower().endswith('.mp4') and '__MACOSX' not in i]
if not n: sys.exit('PARE: o zip nao tem mp4')
with z.open(n[0]) as o, open(sys.argv[2], 'wb') as d: shutil.copyfileobj(o, d)
PY
fi
MP4=$(ls $A/*.mp4 | head -1)
PDF=$(ls $A/*.pdf 2>/dev/null | head -1 || true); [ -n "$PDF" ] || para "falta o PDF em arquivos/"
PNG=$(ls $A/*.png 2>/dev/null | head -1 || true); [ -n "$PNG" ] || para "falta o logo (.png) em arquivos/"

echo "== APIs"
g services enable compute.googleapis.com config.googleapis.com runtimeconfig.googleapis.com \
  cloudbuild.googleapis.com cloudresourcemanager.googleapis.com iam.googleapis.com storage.googleapis.com

echo "== Bucket"
existe g storage buckets describe gs://$BKT || \
  g storage buckets create gs://$BKT --location=$R --default-storage-class=STANDARD \
    --no-uniform-bucket-level-access --no-public-access-prevention
g storage cp "$MP4" gs://$BKT/intro.mp4 --content-type=video/mp4
g storage cp "$PDF" gs://$BKT/guia.pdf --content-type=application/pdf
g storage cp "$PNG" gs://$BKT/logo.png --content-type=image/png
# So o video e o PDF ficam publicos (o logo sobe pelo Moodle)
for o in intro.mp4 guia.pdf; do
  g storage objects update gs://$BKT/$o --add-acl-grant=entity=allUsers,role=READER >/dev/null
done

echo "== Conferencia (acesso anonimo: 200, 200 e 403)"
sleep 3
for o in intro.mp4 guia.pdf logo.png; do
  printf '%s  %s\n' "$(curl -s -o /dev/null -w '%{http_code}' $URLB/$o)" "$URLB/$o"
done
echo "OK parte 1"
