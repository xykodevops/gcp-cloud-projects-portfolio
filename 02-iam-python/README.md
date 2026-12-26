# IAM: conta de serviço para automação em Python

![Arquitetura](../imagens/02-arquitetura.png)

## Contexto
Dar a scripts Python acesso ao Cloud Storage sem usar a conta pessoal: uma conta de serviço com um único papel e uma chave de vida curta.

## O que fiz
1. `preparar.sh` cria a configuração do `gcloud`, o projeto, o vínculo de faturamento, a conta `automation` e a chave.
2. `list_storage.py` lista os buckets com essa chave.
3. `create_and_list_storage.py` cria um bucket e lista de novo.
4. `limpar.sh` apaga os buckets e revoga a chave.

```bash
export PROJETO=id-do-projeto-novo PROJETO_ORIGEM=projeto-com-faturamento
bash preparar.sh
pip install google-cloud-storage   # em um ambiente virtual
gcloud storage buckets create gs://$PROJETO-01 --location=us-central1 --uniform-bucket-level-access --public-access-prevention
python create_and_list_storage.py ~/.gcp-lab-keys/automation.json $PROJETO-02
bash limpar.sh
```

## Decisões
- **Chave revogada no mesmo dia**, na nuvem e no disco. Em produção, eu usaria identidade federada ou conta anexada ao recurso, sem chave em arquivo.
- **Buckets com acesso uniforme e acesso público bloqueado** já na criação.
- **Nova tentativa ao conceder o papel**, porque uma conta recém-criada leva alguns segundos para ser reconhecida.

## Evidência
![Buckets criados](../imagens/02-buckets.png)

## Limite
`Storage Admin` no projeto inteiro é amplo. Atende ao lab; em produção, o papel ficaria restrito aos buckets necessários.
