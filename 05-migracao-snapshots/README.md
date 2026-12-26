# Migração de Oregon para Sydney por snapshots

![Arquitetura](../imagens/05-arquitetura.png)

## Contexto
Uma aplicação Node.js e o seu banco MySQL precisam mudar dos EUA para a Austrália, com os dados íntegros.

## O que fiz
1. `01-origem.sh` monta o ambiente em Oregon: banco, aplicação e TLS entre os dois.
2. `02-migrar.sh` para a origem, tira os snapshots, cria discos e VMs em Sydney e aponta a aplicação para o novo banco.
3. `03-limpar.sh` apaga a origem. Com o argumento `tudo`, apaga também Sydney.

Coloque em `material/` o `app.zip` (aplicação Node.js que lê `DB_HOST` e `DB_PASSWORD` do ambiente) e o `esquema.sql` (cria o banco `clinic`, com a tabela `patient`).

## Decisões
- **VMs paradas antes do snapshot**, para o banco ser copiado em estado consistente. O preço é a janela fora do ar.
- **Aplicação como serviço systemd**, com o endereço do banco em um arquivo de ambiente: na migração, troca-se uma linha.
- **MySQL 8.4 LTS e Node.js 22**, porque a série 8.0 do MySQL chegou ao fim do suporte em abril de 2026.
- **TLS entre aplicação e banco:** o driver `mysql2` atual recusa o login sem criptografia.

## Resultados
- 8 minutos entre parar a origem e a aplicação responder em Sydney.
- Snapshots de 818 MB e 897 MB, a partir de discos de 10 GB.
- 3 registros na origem e 3 no destino.

![Fim da migração](../imagens/05-migracao.png)
![VMs nas duas regiões](../imagens/05-vms.png)

## Limite
Com uma base grande, a janela cresce. Aí a escolha seria replicar o banco antes e só virar a chave no fim.
