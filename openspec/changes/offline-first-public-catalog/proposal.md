# Proposal

## Why

Os painéis de prestador e a vitrine do turista exibem dados estáticos ou
armazenados somente no dispositivo, portanto não representam o perfil de quem
entrou nem podem compartilhar itens entre contas e dispositivos. O produto
precisa de uma base offline-first que mantenha a experiência utilizável sem
rede e, ao reconectar, publique dados consistentes e autorizados no backend
compartilhado.

## What Changes

- Criar uma camada reutilizável de dados offline-first: repositórios locais,
  metadados de sincronização, outbox persistente, tentativas e reconciliação
  com a API. A UI continuará lendo e gravando somente por essa camada local.
- Persistir em cache a projeção pública do perfil autenticado, o catálogo
  próprio e a vitrine pública mais recente, indicando ao usuário conteúdo
  pendente, falho ou desatualizado.
- Criar contratos e persistência Laravel para itens de catálogo de barqueiro,
  guia, artesã e cozinheira, incluindo autoria, UUID do cliente, versão,
  publicação e regras de autorização. O login e a gestão de credenciais não
  serão alterados.
- Fazer os painéis renderizarem dados reais do perfil autenticado em vez dos
  nomes e descrições demonstrativos, usando uma leitura autenticada de perfil
  sem modificar o fluxo de login existente.
- Substituir as experiências de demonstração por uma projeção pública
  paginada e filtrável de itens publicados por prestadores verificados de
  qualquer conta, mantida no cache para consulta offline.
- Migrar o esquema Hive sem atribuir automaticamente registros existentes a
  uma conta. Registros legados permanecerão não associados e não poderão ser
  enviados nem publicados até uma resolução explícita futura.
- **BREAKING**: instalações que tinham catálogos somente locais deixarão de
  tratá-los como pertencentes a uma conta ou como conteúdo público automático;
  somente registros associados e sincronizados poderão ser publicados.

## Capabilities

### New Capabilities

- `identity/authenticated-profile`: disponibiliza e mantém em cache os dados
  públicos do perfil da sessão para os painéis pós-login.
- `sync/offline-data-sync`: fornece o contrato reutilizável de escrita local,
  outbox, sincronização idempotente, pull incremental, conflitos e estados de
  sincronização para os domínios que o adotarem.
- `provider/remote-catalog-publication`: mantém os catálogos próprios dos
  prestadores com autoria, publicação, mídia e sincronização autorizada.
- `tourism/public-experience-catalog`: permite ao turista consultar offline a
  projeção pública, filtrável e paginada dos itens publicados por prestadores.

### Modified Capabilities

- Nenhuma. Não existem especificações duráveis em `openspec/specs/` neste
  repositório; as mudanças OpenSpec anteriores ainda não foram arquivadas.

## Impact

- Flutter: modelos de sessão/perfil, Hive e migrações, repositórios de
  catálogos, controlador de sincronização, cliente HTTP autorizado, painéis
  de prestador, vitrine turística, imagens offline e feedback de estado.
- Laravel: migrations/tabelas de catálogo e mídia, relações com `users`,
  políticas, Form Requests, controllers, recursos de resposta e endpoints
  autenticados e públicos.
- API: leitura de perfil atual, operações idempotentes de catálogo e feed
  público paginado com filtros e cursor de atualização.
- Dependências: mecanismo para observar conectividade/retomada de app e,
  caso necessário após avaliação de compatibilidade multiplataforma, suporte
  a fila HTTP e upload resiliente de mídia.
- Planejamento relacionado: a mudança ativa `add-offline-provider-catalogs`
  deliberadamente exclui API remota, sincronização e escopo por autenticação;
  esta proposta introduz esses comportamentos sem alterar o fluxo de login ou
  cadastro que também permanece parcialmente planejado em outras mudanças.
