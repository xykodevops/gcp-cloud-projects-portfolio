"""Cria um bucket regional e lista os buckets, usando a chave de uma service account."""
import sys

from google.cloud import storage

if len(sys.argv) != 3:
    sys.exit("uso: python create_and_list_storage.py CHAVE.json NOME-DO-BUCKET")

client = storage.Client.from_service_account_json(sys.argv[1])

bucket = client.bucket(sys.argv[2])
bucket.iam_configuration.uniform_bucket_level_access_enabled = True
bucket.iam_configuration.public_access_prevention = "enforced"
client.create_bucket(bucket, location="us-central1")

print(f"Projeto: {client.project}")
for item in client.list_buckets():
    print(item)
