# Um IP global, duas regiões

![Arquitetura](../imagens/06-arquitetura.png)

## Contexto
O mesmo site precisa atender a Europa e os EUA a partir da região mais próxima, sem o usuário escolher endereço.

## O que fiz
1. `01-apps.sh` publica o site no Cloud Run da Finlândia e no dos EUA.
2. `02-lb.sh` cria o Load Balancer global com um NEG serverless por região.
3. `03-testar.sh paris` e `03-testar.sh oregon` abrem o navegador saindo de cada continente.
4. `04-limpar.sh` apaga tudo.

Coloque em `material/` os arquivos `site-finland.zip` e `site-usa.zip`: um site Flask com um `Dockerfile` (que será substituído) e `app.py`. O teste reconhece cada versão pelas imagens `flag-finland` e `flag-us`; ajuste em `03-testar.sh` se as suas forem outras.

## Decisões
- **Cloud Run aceita tráfego só do Load Balancer.** O endereço direto do serviço não responde ao público.
- **Load Balancer global atual** (`EXTERNAL_MANAGED`), no lugar do clássico.
- **Contêiner modernizado:** Python 3.13 com gunicorn e usuário sem root, no lugar de Ubuntu 18.04 com Python 2.7 em modo debug.
- **Teste sem extensão de VPN de terceiros:** uma VM pequena em cada continente e um túnel SSH.

## Resultados
O mesmo IP entregou a versão da Finlândia para quem saiu de Paris e a dos EUA para quem saiu de Oregon. A propagação do Load Balancer levou de 2 a 3 minutos.

![Teste nas duas regiões](../imagens/06-teste-regioes.png)

## Limite
O lab usa HTTP. Em produção, entram domínio, certificado gerenciado e redirecionamento para HTTPS.
