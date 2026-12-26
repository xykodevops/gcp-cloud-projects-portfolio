# Cloud SQL em alta disponibilidade e aplicação no GKE

![Arquitetura](../imagens/07-arquitetura.png)

## Contexto
Aplicação e banco rodavam em VMs. Aqui, o banco vai para o Cloud SQL com uma réplica em outra zona, a aplicação vai para o GKE, e um failover de verdade mostra o que o usuário sente.

## O que fiz
1. `01-infra.sh` cria a rede privada, o Cloud SQL (zonas a e b), o cluster e a imagem.
2. `02-migrar.sh` leva os dados da VM para o Cloud SQL, compara as contagens e publica a aplicação.
3. `03-failover.sh` provoca o failover e mede a aplicação a cada segundo.
4. `04-limpar.sh` apaga tudo.

Depende das VMs de Sydney criadas em [05-migracao-snapshots](../05-migracao-snapshots/). Um `material/carga.sql` com registros fictícios é opcional.

## Decisões
- **Pool de conexões na aplicação.** Com conexão única, a queda do banco pode derrubar o processo; com pool, a aplicação responde erro e volta sozinha.
- **Banco sem IP público e com TLS exigido.** A aplicação valida o certificado do servidor.
- **Senha aleatória em Secret do Kubernetes**, em vez de texto no YAML.
- **Conferência antes de publicar:** se as contagens de origem e destino não batem, o script para.

## Resultados
| Momento | O que aconteceu |
|---|---|
| 15:29:49 | Failover pedido |
| 15:30:10 | Aplicação começa a responder HTTP 500 |
| 15:30:28 | Aplicação volta a responder HTTP 200 |
| 15:30:37 | Operação concluída, primária na zona b |

**18 segundos fora do ar**, com os 12 registros íntegros.

![Failover medido](../imagens/07-failover.png)
![Operações do Cloud SQL](../imagens/07-operacoes.png)
![Zona atual](../imagens/07-zona-b.png)

## Lição
Depois do failover, a página Configurations da console continuou mostrando a zona antiga. A zona em uso aparece na Overview, em "Located in".
