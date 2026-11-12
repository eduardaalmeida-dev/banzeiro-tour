# Proposal

## Why

O README atual apresenta o Banzeiro Tour principalmente como um aplicativo com login, sem contextualizar sua proposta acadêmica de ecoturismo e serviços locais na Amazônia. A primeira versão de apresentação no GitHub precisa seguir o modelo fornecido pelo usuário, refletir o artigo corrigido e comunicar que o projeto está em desenvolvimento e terá sua documentação atualizada gradualmente.

## What Changes

- Reestruturar somente o `README.md` da raiz, em português, seguindo a sequência do modelo: cabeçalho centralizado, Sobre o Projeto, Demonstração, Tecnologias Utilizadas, Começando, Como Usar, Estrutura de Pastas, Testes, Contribuindo, Licença, Autor(es), Agradecimentos e rodapé.
- Usar o logo existente, descrição própria, badges pertinentes e os links reais de `eduardaalmeida-dev/banzeiro-tour`, removendo os exemplos genéricos do modelo.
- Apresentar turismo de base comunitária, visibilidade dos prestadores, conectividade limitada, abordagem offline-first, Passaporte Verde Comunitário e ODS 8 como fundamentos e objetivos do artigo, distinguindo proposta, prototipação e implementação parcial.
- Declarar explicitamente que esta é a primeira versão do README de um projeto acadêmico em desenvolvimento. Não criar uma especificação formal de requisitos funcionais nem marcar os requisitos do artigo como concluídos.
- Descrever a base técnica existente, os limites atuais, a instalação e as verificações do repositório sem prometer reservas, pagamentos, avaliações, mapas offline ou gamificação operacionais.
- Manter seções sem material confirmado com avisos textuais honestos: demonstrações ainda não disponibilizadas e ausência de licença própria na raiz. Não criar arquivos de licença, mídia ou guias adicionais nesta mudança.

## Capabilities

### New Capabilities

Nenhuma. A mudança é exclusivamente documental e não introduz comportamento no aplicativo ou na API.

### Modified Capabilities

Nenhuma. `skip_specs: true` declara a dispensa de deltas de requisitos; não serão criados requisitos de produto para representar uma edição de README.

## Impact

- Implementação futura limitada ao `README.md`; planejamento nesta pasta OpenSpec.
- Fontes: modelo Markdown colado pelo usuário, artigo corrigido de 24 páginas fornecido localmente, README atual, manifestos, configuração e código existente.
- Exige conciliar PostgreSQL previsto no artigo com SQLite padrão configurável no backend e Hive CE efetivamente usado no dispositivo; também explicitar que a verificação automática atual dos prestadores não equivale à homologação prévia prevista no artigo.
- Sem mudanças em código, banco de dados, dependências, contratos HTTP ou requisitos funcionais; sem publicar, fazer commit ou enviar alterações ao GitHub.
