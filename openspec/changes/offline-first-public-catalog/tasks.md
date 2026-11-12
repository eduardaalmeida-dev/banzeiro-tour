# Tasks

## 1. Contratos remotos e autorização de catálogo

- [x] 1.1 Criar migrations e modelos Laravel para saídas, trilhas, artesanatos, refeições e mídia remota com user_id, client_uuid, version, estado de publicação e timestamps; verificar com testes de migrations e relações que os campos operacionais e a autoria são preservados.
- [x] 1.2 Implementar policies, Form Requests e recursos de resposta para que cada prestador consulte e altere somente os próprios itens; verificar com testes feature que uma conta não lê nem modifica dados privados de outra.
- [x] 1.3 Implementar GET /api/me, as rotas autenticadas de catálogo próprio e criação/atualização idempotente por client_uuid; verificar com testes feature que reenvios retornam um único recurso canônico e que a versão é incrementada.
- [x] 1.4 Implementar resposta de conflito para versão desatualizada e o envio de mídia vinculado a um item próprio; verificar com testes feature os status de conflito, o payload canônico e o bloqueio de upload não autorizado.
- [x] 1.5 Implementar o endpoint público paginado e filtrável de experiências normalizadas, expondo somente itens publicados de prestadores verificados; verificar com testes feature categorias, busca, cursor, privacidade e exclusão de itens pendentes.

## 2. Persistência local e modelos offline-first

- [x] 2.1 Evoluir a versão Hive da estrutura atual para incluir perfis, feed público, cursores, outbox e metadados de sincronização; verificar com testes de migração que caixas v1 são preservadas como legadas sem owner_user_id e nunca recebem proprietário automaticamente.
- [x] 2.2 Estender os modelos locais dos quatro catálogos com autoria, UUID, identidade remota, versão, publicação e estado de sincronização; verificar serialização, limites existentes e isolamento por proprietário em testes unitários.
- [x] 2.3 Criar repositórios locais para perfil autenticado, catálogo próprio, experiências públicas e operações pendentes, garantindo escrita atômica de item e outbox; verificar criação offline, reinicialização e leitura por conta em testes de repositório.
- [x] 2.4 Criar modelos de mídia pendente e armazenamento local associado ao item; verificar que uma imagem permanece disponível offline e que registros legados continuam em quarentena sem entrar na fila.

## 3. Cliente de API e motor de sincronização

- [x] 3.1 Criar cliente autorizado que use a sessão existente sem alterar login ou cadastro, consumindo perfil, catálogo próprio, upload de mídia e feed público; verificar headers, mapeamento de respostas, timeout e erros com clientes HTTP falsos.
- [x] 3.2 Implementar o despachante de outbox com ordem por proprietário e recurso, UUID idempotente, tentativas, backoff e estados pending, syncing, synced e failed; verificar reenvio após falha e ausência de duplicação em testes unitários.
- [x] 3.3 Implementar pull incremental independente para perfil, catálogo próprio e feed público, persistindo cursores e sem sobrescrever alterações locais pendentes; verificar atualização entre duas cópias de repositório em testes de sincronização.
- [x] 3.4 Implementar o estado de conflito que retém snapshots local e remoto e as ações de descartar alteração local ou conservar rascunho; verificar que um conflito nunca substitui silenciosamente o dado local em teste de controlador.
- [x] 3.5 Conectar o sincronizador à inicialização, retorno ao primeiro plano, indícios de conectividade e nova tentativa manual, tratando HTTP como sinal definitivo de alcance; verificar em teste de widget/controlador que falha de rede preserva a fila e que retry a libera.

## 4. Painéis e formulários de prestador

- [x] 4.1 Passar o perfil autenticado cacheado pelo resolvedor de destino e substituir os cabeçalhos estáticos dos quatro painéis; verificar em widgets que cada papel exibe nome, descrição disponível e estado de verificação da conta atual, inclusive após trocar de conta no mesmo dispositivo.
- [x] 4.2 Atualizar os controladores e painéis para consultar somente o catálogo próprio particionado por owner_user_id e apresentar pendência, falha e conflito; verificar em widgets que duas contas no mesmo armazenamento não compartilham itens privados.
- [x] 4.3 Adaptar os quatro formulários para salvar primeiro no repositório local com intenção de publicação e operação de outbox; verificar que uma confirmação offline atualiza o painel imediatamente e persiste após reinício.
- [x] 4.4 Exibir o ciclo de publicação de prestador pendente e o envio posterior de imagens sem alterar os limites de capacidade, estoque ou reservas; verificar em widgets a mensagem pendente e a atualização para sincronizado após confirmação simulada.

## 5. Vitrine turística pública

- [x] 5.1 Substituir DemoDashboardData por repositório de experiências públicas cacheadas, preservando busca, categorias, responsividade e fallback de imagem; verificar em widgets resultados de diferentes prestadores, filtros e estado vazio sem dados públicos.
- [x] 5.2 Adicionar paginação por cursor, atualização sob demanda e indicador de conteúdo desatualizado à tela Explorar; verificar em widgets que páginas não repetem itens e que o último feed conhecido continua navegável offline.
- [x] 5.3 Garantir que cards turísticos exibam somente a projeção pública do servidor; verificar em testes que telefone, e-mail, metadados profissionais e itens de prestadores não verificados não aparecem.

## 6. Validação integrada

- [x] 6.1 Executar a suíte Laravel para autorização, idempotência, conflito, mídia e feed público; verificar que os testes feature e unitários do backend passam sem alterar as rotas de login e cadastro.
- [x] 6.2 Executar dart format, flutter analyze e flutter test; verificar que testes de migração Hive, repositórios, sincronização, painéis e vitrine passam nos alvos suportados.
- [x] 6.3 Validar manualmente o fluxo em dois dispositivos ou perfis isolados: cadastro offline, reinício, reconexão, publicação por prestador verificado e exibição para turista; verificar que nenhuma operação privada ou registro legado é publicado indevidamente.

## Workflow follow-up

- Revisar a política de homologação de prestadores e a estratégia de token antes de disponibilizar o recurso em produção.
- Arquivar a mudança OpenSpec após a implementação e a validação de todos os itens.

