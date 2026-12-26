"""Lista os buckets do projeto usando a chave de uma service account."""
import sys

from google.cloud import storage

if len(sys.argv) != 2:
    sys.exit("uso: python list_storage.py CHAVE.json")

client = storage.Client.from_service_account_json(sys.argv[1])
print(f"Projeto: {client.project}")
for bucket in client.list_buckets():
    print(bucket)
