# Onboarding automático no Moodle

![Arquitetura](../imagens/08-09-arquitetura.png)

## Contexto
O RH precisa dar acesso ao portal de treinamentos a cada pessoa contratada. Em vez de abrir o Moodle e cadastrar à mão, preenche um formulário, e o usuário é criado na hora.

São dois projetos do bootcamp em sequência: o portal (parte 1) e a automação (parte 2).

## O que fiz
| Etapa | Script ou tela |
|---|---|
| Bucket com o vídeo e o PDF do curso | `01-bucket-conteudo.sh` |
| Moodle 4.5 em uma VM e2-medium | Marketplace, deployment `moodle-1` em `us-central1-c` |
| IP fixo e conferência do site | `02-conferir-moodle.sh` |
| Web Service REST com a função `core_user_create_users` | administração do Moodle |
| Token validado e guardado como segredo | `03-token.sh` |
| Função em Python no Cloud Run | `04-backend.sh`, código em [`backend/`](backend/) |
| Formulário estático | `05-frontend.sh`, código em [`frontend/`](frontend/) |
| Limpeza completa | `06-limpar.sh` |

Coloque em `arquivos/` um vídeo `.mp4`, um PDF e um logo `.png`.

## Decisões
- **Token no Secret Manager**, lido por uma conta de serviço que só tem acesso a ele. Na chamada ao Moodle, vai no corpo, fora da URL e dos logs do Apache.
- **Senha aleatória para cada usuário**, no lugar de uma senha fixa para todos.
- **Validação na função:** campos obrigatórios, formato do e-mail e nome de usuário em minúsculas, que é o que o Moodle aceita. Erros voltam com HTTP 400 ou 502.
- **CORS restrito** à origem do formulário.
- **IP da VM fixado:** o Moodle grava o endereço na instalação, e o site quebra se ele mudar.

## O que mudou desde a gravação do curso
O projeto original usa o Deployment Manager, que perdeu o suporte em março de 2026. O Marketplace hoje implanta a mesma solução com Terraform, pelo Infrastructure Manager.

## Resultados
O log da função e a lista de usuários do Moodle mostram o mesmo cadastro, feito pelo formulário.

![Formulário](../imagens/09-formulario.png)
![Log da função](../imagens/09-log-funcao.png)
![Usuário no Moodle](../imagens/09-usuario-moodle.png)
![Deployment](../imagens/08-deployment.png)

## Limites
- **A função é pública**, como no projeto original: quem tiver o endereço pode criar usuários. Em produção, exigiria login do RH.
- **O Moodle está em HTTP.** Antes de uso real, precisa de domínio e certificado.
- **A senha não é enviada a ninguém.** O usuário teria que redefini-la, o que depende de configurar e-mail no Moodle.
