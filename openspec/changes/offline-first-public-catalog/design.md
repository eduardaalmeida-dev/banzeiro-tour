# Design

## Context

Veja proposal.md para a motivação e os quatro specs delta para o contrato de
comportamento. O Flutter já inicializa uma base Hive CE antes de abrir a UI,
mas seus quatro catálogos usam caixas globais sem user_id, identidade remota
ou estado de sincronização. ProviderCatalogController consulta essas caixas
diretamente. TouristExplorePage ainda obtém cards de DemoDashboardData. No
backend Laravel existem apenas registro e login; os perfis relacionados contêm
dados úteis, mas não há rota autenticada de perfil, políticas de catálogo nem
recursos públicos.

Esta mudança não altera login, cadastro, credenciais ou ciclo de token. Ela
assume que um token válido já pode ser lido pela sessão existente. Caso ele
não esteja disponível, a sincronização falha de modo recuperável, sem tentar
reautenticar a pessoa.

## Goals / Non-Goals

**Goals:**

- Fazer do armazenamento local a origem imediata de leitura e escrita para os
  domínios incluídos, com uma infraestrutura reutilizável em novos domínios.
- Sincronizar catálogos próprios e mídias de maneira idempotente, autorizada e
  resistente a reinicialização, falha de rede e repetição de requisição.
- Projetar no servidor um feed público que combine os quatro tipos de catálogo
  sem expor dados privados de prestadores.
- Substituir a identidade de demonstração dos painéis por perfil autenticado
  em cache, mantendo informações visíveis enquanto offline.

**Non-Goals:**

- Alterar endpoints, credenciais, logout, expiração, renovação ou revogação de
  token. O cliente deve, porém, persistir o token já retornado pelo login ou
  cadastro e ativar a representação local da conta correspondente.
- Entregar reserva, pagamento, voucher, avaliações, chat, edição/exclusão
  completa de catálogo ou uma interface administrativa de homologação.
- Fazer sincronização contínua em segundo plano garantida pelo sistema
  operacional. A entrega sincroniza ao iniciar, retomar, receber indicação de
  conectividade e por pedido explícito do usuário.

## Decisions

### 1. Separar modelos locais, envelopes de sincronização e projeções de leitura

O Hive evoluirá da versão 1 para a versão 2. As caixas existentes de itens
continuarão a guardar os dados específicos de cada tipo, mas cada registro novo
passará a ter client_uuid, owner_user_id, server_id opcional, version,
updated_at, publication_state e metadados locais de sincronização. O estado de
UI não será enviado como atributo de negócio ao servidor.

Novas caixas manterão perfis autenticados por usuário, experiências públicas,
cursor de leitura, operações de outbox e mídia pendente. A outbox terá uma
operação serializável com UUID, dono, tipo de recurso, ação (create, update,
delete para expansão futura), payload, dependências de mídia, tentativas,
próximo horário de tentativa, último erro e estado.

Cada repositório grava, na mesma unidade local observável, o registro e uma
operação pendente. Os widgets consomem somente repositórios e controladores;
nenhuma tela ou formulário faz HTTP diretamente.

Alternativas consideradas:

- Usar apenas estado em memória e enviar HTTP na confirmação. Rejeitada porque
  perde alterações ao fechar o app e não funciona offline.
- Substituir Hive por uma base relacional. Rejeitada nesta mudança porque Hive
  já é a base multiplataforma do projeto e uma migração de tecnologia não é
  necessária para os envelopes propostos.

### 2. Isolar o cache por proprietário e colocar registros antigos em quarentena

Registros privados e operações serão consultados por owner_user_id. A versão
2 copiará ou marcará os itens atuais sem proprietário como legados; eles não
receberão usuário por inferência, não entrarão na outbox e não aparecerão no
feed público. O app preservará esses dados localmente para recuperação futura,
mas não os exibirá como catálogo sincronizável da sessão atual.

O catálogo público é uma coleção separada, sem dados privados, disponível para
qualquer turista no mesmo dispositivo a partir do último pull. Sua atualização
nunca mistura itens privados de uma conta com o feed compartilhado.

Alternativa considerada: associar todos os dados existentes ao próximo usuário
que fizer login. Rejeitada porque permitiria que uma pessoa publicasse itens
de outra conta em dispositivos compartilhados.

### 3. Criar um coordenador de sincronização reutilizável e orientado à outbox

Um SyncCoordinator executará operações da outbox em ordem por proprietário e
recurso, impedindo duas escritas simultâneas do mesmo item. Ele roda no
bootstrap após os repositórios, em retorno ao primeiro plano, quando uma
indicação de conectividade ocorre e mediante ação manual de nova tentativa.
Conectividade será apenas um gatilho: sucesso depende da resposta HTTP, e
erros transitórios aplicam backoff sem descartar a operação.

Após enviar uma operação, o coordenador grava a representação canônica e sua
versão retornadas pelo servidor e marca a operação como sincronizada. Ele
depois executa pulls incrementais do perfil, do catálogo próprio e do feed
público usando cursores independentes. Operações pendentes locais não são
substituídas por um pull.

Alternativas consideradas:

- Um endpoint de sincronização monolítico com todos os tipos de recurso.
  Rejeitado inicialmente, pois reduziria validações e políticas específicas de
  cada recurso Laravel. O cliente usa uma outbox comum que despacha para
  endpoints REST tipados com o mesmo envelope de idempotência.
- Confiar apenas no indicador de rede. Rejeitado porque uma interface de rede
  ativa não garante acesso ao servidor.

### 4. Usar REST tipado, UUID do cliente e versão otimista no Laravel

As tabelas remotas de saídas, trilhas, artesanatos e refeições terão user_id,
client_uuid, version, publication_state, published_at e timestamps, além dos
campos de negócio atuais. client_uuid será único no escopo do proprietário e
do tipo de recurso. Alterações protegidas enviarão a versão conhecida; uma
versão divergente recebe resposta de conflito com a representação canônica.

O backend disponibilizará, sob auth:sanctum, uma leitura de perfil atual e
rotas de consulta, criação e alteração do catálogo próprio. Form Requests
validam o payload por tipo; policies conferem que a conta é proprietária;
resources retornam somente a forma contratada. Cada criação usa o UUID como
chave de idempotência, portanto reenvios devolvem o mesmo recurso em vez de
duplicar.

O feed público será uma consulta separada, paginada e filtrável, que normaliza
os quatro tipos em um card de experiência. Ele inclui apenas itens com intenção
de publicação pertencentes a prestadores verificados. A confirmação de um
cadastro representa essa intenção; prestadores não verificados continuam vendo
o item como pendente em seu catálogo próprio. Nenhuma interface de aprovação é
criada aqui: a alteração de verificação no banco ou processo existente torna o
item elegível no próximo pull.

Rotas propostas:

    GET    /api/me
    GET    /api/me/catalog/{type}
    POST   /api/me/catalog/{type}
    PATCH  /api/me/catalog/{type}/{clientUuid}
    POST   /api/me/catalog/{type}/{clientUuid}/media
    GET    /api/experiences?category=&query=&cursor=

O URL de mídia é retornado apenas na projeção pública ou no catálogo do dono.
Arquivos locais são enviados depois que a criação do item foi confirmada; a
operação de mídia depende da operação do item e pode ser reenviada sem criar
outro item.

Alternativas consideradas:

- Expor diretamente as quatro tabelas a turistas. Rejeitada porque o cliente
  precisaria conhecer diferenças internas e teria maior risco de campos
  privados aparecerem nos cards.
- Publicar itens de todos os prestadores, inclusive pendentes. Rejeitada para
  preservar a homologação já registrada nos perfis de prestador.

### 5. Tratar conflito como estado recuperável, não como sobrescrita silenciosa

O servidor rejeita alterações feitas sobre uma versão desatualizada e retorna a
versão atual. O cliente mantém o payload local e o snapshot remoto no registro
de conflito. A UI informa o conflito e oferece descartar a alteração local para
usar a versão do servidor ou manter o rascunho local para revisão; uma nova
tentativa que substitua a versão remota não será feita automaticamente.

No primeiro recorte, a solução de conflito não exige edição campo a campo. O
objetivo é evitar perda silenciosa enquanto uma experiência de mesclagem mais
rica pode ser adicionada como mudança futura.

### 6. Conectar painéis e vitrine a projeções locais

RoleLandingPage receberá uma identidade de perfil em vez de somente o enum, e
encaminhará a representação local aos quatro painéis. Os cabeçalhos usarão o
nome e a descrição pública armazenados; campos sem valor estruturado, como
comunidade ou estabelecimento, permanecem ausentes em vez de inventar texto de
demonstração.

TouristExplorePage trocará DemoDashboardData por um repositório de experiências
públicas. Busca e filtros operam sobre a coleção cacheada e a paginação solicita
a próxima página somente quando possível. Um indicador comunica conteúdo
pendente de atualização, sem esconder os resultados locais.

Alternativa considerada: manter dados de demonstração como fallback automático
para cache vazio. Rejeitada porque confundiria conteúdo real com publicado e
contradiria o estado vazio exigido pelo novo contrato.

## Risks / Trade-offs

- [A sessão existente não fornece token ao sincronizador] -> expor erro
  recuperável e coordenar a integração posterior com a mudança de sessão, sem
  persistir ou validar credenciais nesta entrega.
- [Conflitos de duas instalações da mesma conta] -> versão otimista, resposta
  de conflito e retenção do rascunho local até decisão explícita.
- [Mídia grande aumenta filas e consumo local] -> limitar tamanho/qualidade no
  cliente, enviar mídia separadamente e manter fallback visual.
- [Conectividade não implica servidor alcançável] -> tratar a resposta HTTP
  como sinal definitivo e usar backoff para falhas transitórias.
- [Migração pode tornar itens antigos invisíveis no painel sincronizável] ->
  preservar registros sem dono em quarentena e comunicar a quebra de contrato
  sem atribuição implícita.
- [Feed público pode crescer] -> cursor, paginação, filtros no servidor e
  cache limitado às páginas já consultadas.

## Migration Plan

1. Adicionar migrations Laravel, models, relações, policies, validações,
   recursos e rotas protegidas, mantendo as rotas atuais de login e registro
   inalteradas.
2. Elevar a versão Hive e criar caixas de perfil, outbox, cursores, feed
   público e metadados; preservar os itens v1 como legados sem proprietário.
3. Adicionar modelos locais e remotos, repositórios, cliente autorizado e
   coordenador de sincronização com testes isolados antes de alterar as telas.
4. Migrar painéis de prestador para perfil e catálogo próprio locais; migrar a
   vitrine do turista para o feed público cacheado; adicionar feedback de
   pendência, falha, conteúdo desatualizado e conflito.
5. Validar uma atualização com criação offline, reinício, sincronização,
   segunda instalação e consulta turística pública. Para reversão, manter as
   caixas locais v1 e v2 sem downgrade destrutivo; desativar as novas telas e
   rotas não deve apagar itens legados ou operações pendentes.

