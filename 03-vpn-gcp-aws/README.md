# VPN de alta disponibilidade entre Google Cloud e AWS

![Arquitetura](../imagens/03-arquitetura.png)

## Contexto
Duas redes privadas, uma em cada nuvem, precisam conversar por IP interno, com redundância e sem configuração manual.

## O que fiz
Terraform cria 41 recursos nas duas nuvens: redes, sub-redes, firewall, gateways, quatro túneis IPsec, sessões BGP e uma VM de teste de cada lado.

```bash
cp terraform.tfvars.example terraform.tfvars   # informe o projeto
gcloud auth application-default login          # GCP; na AWS, o perfil padrao
terraform init && terraform plan -out=tfplan && terraform apply tfplan
gcloud compute ssh tcb-gcp-vm-01 --zone=us-west1-a --command='ping -c4 172.16.0.100'
terraform destroy
```

## Decisões
- **Providers atuais:** AWS 5.x e Google 6.x, no lugar das versões 4.x do material original. Isso exigiu trocar `vpc = true` por `domain = "vpc"` no Elastic IP.
- **Nenhuma chave nova:** credencial padrão do `gcloud` e perfil da AWS CLI, em vez de arquivo JSON e usuário administrador criados para o lab.
- **Estado fora do Git:** o `tfstate` guarda as chaves da VPN em texto claro. Com mais de uma pessoa, use um backend remoto com criptografia.

## Resultados
- 4 túneis `Established`, todos com BGP ativo.
- Ping da VM do GCP para a da AWS: 0% de perda, média de 28,9 ms.
- Connectivity Test do Google: `REACHABLE`, com caminhos por dois túneis.

![Túneis](../imagens/03-tuneis.png)
![Ping](../imagens/03-ping.png)

## Limite
A redundância foi desenhada, mas não testei a queda de um túnel.

## Licença
Os arquivos `.tf` e `vm_userdata.sh` derivam de código da Google sob [Apache 2.0](LICENSE), com os avisos originais mantidos.
