# De uma VM com Apache para um contêiner no GKE

![Arquitetura](../imagens/04-arquitetura.png)

## Contexto
Um portal legado roda em Apache dentro de uma VM. A ideia é levá-lo para o Kubernetes sem reescrever a aplicação, com o Migrate to Containers (`m2c`).

## O que fiz
| Passo | Onde roda | Script |
|---|---|---|
| Cria a VM de origem, a VM de migração e o cluster | estação | `01-criar.sh` |
| Instala `m2c`, Docker, Skaffold e `kubectl` | VM de migração | `02-ferramentas.sh` |
| Copia o disco, gera os artefatos e publica no GKE | VM de migração | `03-migrar.sh` |
| Apaga tudo | estação | `04-limpar.sh` |

```bash
export PROJETO=id-do-projeto URL_DO_SITE=https://.../site.zip   # zip com index.html na raiz
bash 01-criar.sh
gcloud compute scp 02-ferramentas.sh 03-migrar.sh tcb-vm:~ --zone=us-west1-a --project=$PROJETO
```

Depois, dentro da `tcb-vm`: `bash 02-ferramentas.sh`, sair, entrar de novo (por causa do grupo do Docker) e `bash 03-migrar.sh`.

## Decisões
- **Máquinas menores:** e2-small, e2-medium e e2-standard-2 no lugar da linha n1.
- **Porta 80 aberta só para a VM da aplicação**, por tag de rede.
- **Imagem do sistema por família**, para não depender de uma versão retirada do catálogo.

## Resultados
- Aplicação respondendo pelo IP do LoadBalancer, com 1/1 réplica.
- Imagem de 2,3 GB, baixada pelo nó em 3m58s.

![Recursos no GKE](../imagens/04-gke.png)

## Lição
Converter a VM inteira resolve rápido, mas gera uma imagem enorme para um site estático. Serve para sair do datacenter; o passo seguinte seria uma imagem só com o servidor web e os arquivos.
