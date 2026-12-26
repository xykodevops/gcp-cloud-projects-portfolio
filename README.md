# Oito projetos no Google Cloud

Redes, contêineres, dados e serverless no Google Cloud, com os scripts que rodei, as medições e as evidências.

**Artigo:** [Oito projetos no Google Cloud: de uma VPN multicloud a um onboarding automatizado](https://medium.com/@xyko/oito-projetos-no-google-cloud-de-uma-vpn-multicloud-a-um-onboarding-automatizado-e12a34aeb034)

![Oito projetos no Google Cloud](imagens/capa.png)

São os oito projetos práticos do Bootcamp Google Cloud (The Cloud Bootcamp), executados entre 23 e 26 de dezembro de 2026. Os cenários e as empresas são fictícios. O material do curso foi gravado há alguns anos, então boa parte do trabalho foi atualizar versões, trocar serviços descontinuados e transformar passos manuais em scripts.

## Projetos

| Pasta | O que faz | Resultado medido |
|---|---|---|
| [02-iam-python](02-iam-python/) | Conta de serviço e automação do Cloud Storage em Python | Buckets criados e listados só com o papel necessário |
| [03-vpn-gcp-aws](03-vpn-gcp-aws/) | VPN de alta disponibilidade entre Google Cloud e AWS, por Terraform | 41 recursos, 4 túneis, ping sem perda (28,9 ms) |
| [04-vm-para-gke](04-vm-para-gke/) | Conversão de uma VM com Apache em contêiner no GKE | Imagem de 2,3 GB no ar, 1/1 réplica |
| [05-migracao-snapshots](05-migracao-snapshots/) | Migração de aplicação e banco de Oregon para Sydney | 8 minutos, dados íntegros |
| [06-load-balancing-global](06-load-balancing-global/) | Um IP global para duas regiões do Cloud Run | Paris atendida pela Finlândia, Oregon pelos EUA |
| [07-cloud-sql-ha](07-cloud-sql-ha/) | Banco no Cloud SQL em alta disponibilidade e aplicação no GKE | Failover com 18 s fora do ar, sem perda de registros |
| [08-09-onboarding-moodle](08-09-onboarding-moodle/) | Portal Moodle e criação automática de usuários por formulário | Usuário criado em menos de 1 segundo |

## Decisões que valem para todos

- **Scripts idempotentes:** podem rodar de novo sem duplicar recursos, param com uma mensagem `PARE:` quando falta algo e pedem confirmação antes de apagar.
- **Segredos fora do código:** senhas geradas na hora, em arquivos locais com permissão 600, no Secret Manager ou em Secret do Kubernetes.
- **Menor exposição:** portas abertas só para as VMs que precisam, banco sem IP público e TLS entre aplicação e banco.
- **Custo controlado:** máquinas pequenas, limpeza no fim de cada projeto e conferência com [`ferramentas/conferir-sobras.sh`](ferramentas/conferir-sobras.sh), que lista o que ainda existe sem alterar nada.

## Como usar

Pré-requisitos: `gcloud` autenticado, faturamento ativo e, conforme o projeto, Terraform, `kubectl` e uma conta AWS. **Os recursos cobram por hora**; rode a limpeza no fim.

```bash
export PROJETO=id-do-seu-projeto
cd 06-load-balancing-global
bash 01-apps.sh
```

**Sobre o código:** são os scripts que usei, com nomes de projeto, endereços e senhas trocados por variáveis para publicação. Essa versão parametrizada passou por verificação de sintaxe, mas não foi reexecutada do início ao fim. As aplicações de exemplo pertencem ao curso e não estão aqui: cada README diz o que colocar em `material/` ou `arquivos/`. IPs públicos e e-mails foram cobertos nos prints.

---
Francisco Corrêa (Xyko) · [LinkedIn](https://www.linkedin.com/in/francisco-corr%C3%AAa) · [GitHub](https://github.com/xykodevops) · [Medium](https://medium.com/@xyko) · [Portfólio completo](https://medium.com/@xyko/portf%C3%B3lio-cloud-devops-e-agentes-de-ia-5ae8948780c5)
