# Design

## Context

Motivação em [proposal.md](proposal.md). Esta é uma mudança transversal Flutter/Hive/API/mídia, portanto precisa de decisões de compatibilidade e sincronização antes da implementação. A investigação foi somente leitura; as verificações abaixo descrevem cobertura encontrada, não testes executados nesta etapa.

### O que existe e o que falta

| Área e evidência no repositório | Já existe | Desenvolvimento necessário |
| --- | --- | --- |
| `lib/domain/provider_catalog/models.dart`, `catalog_validation.dart` e `presentation/provider/views/catalog_forms/` | Quatro modelos e formulários com campos operacionais, validação, UUID e metadados de sincronização | Campos de apresentação em todos; preço de trilha; formulário reaproveitado para completar oferta existente |
| `craft_form_page.dart`, `HiveCraftImageRepository`, `ProviderCatalogController` | `image_picker`, câmera/galeria, prévia, recuperação de seleção Android; bytes em `craft_images`; upload enfileirado de artesanato | Generalização para quatro categorias e confirmação recuperável de dados, bytes e fila como conjunto |
| `lib/data/local/local_database.dart` | Hive CE com mapas, schema 2, boxes privadas, públicas, fila e mídia; quarentena de registros v1 sem dono | Migração v3 idempotente, armazenamento genérico de capas e cache persistente de imagens públicas |
| `OfflineCatalogRepository`, `SyncDispatcher`, `SyncPuller`, `SyncCoordinator` | Escrita local com compensação, fila por dono, backoff, conflitos 409, recuperação de perfil e controle de geração de sessão | Dependência explícita para upload, recuperação de operações interrompidas em `syncing`, proteção de revisões locais e download de capas |
| `RemoteCatalogApi` e `api/routes/api.php` | CRUD parcial do catálogo próprio, upload multipart e `GET /api/experiences` público | Estender contratos existentes; o detalhe será atendido pelo próprio feed completo, sem novo endpoint JSON por oferta |
| API: migração `2026_10_27_194735_create_remote_catalog_tables.php`, requests, controllers, policies e resources de catálogo | Quatro tabelas, `catalog_media`, autoria, POST idempotente por dono/UUID e PATCH com versão | Colunas aditivas, vínculo canônico de capa e sua projeção em todas as categorias; upload hoje só atualiza `Craft.photo_path` |
| `PublicExperienceController` / `PublicExperienceResource` | Só publicados de prestadores verificados; título derivado; nome público; preço em três categorias | Comunidade, descrição própria e dados específicos; hoje barco/trilha podem usar descrição do perfil e trilha retorna preço nulo |
| `PublicExperience`, `HivePublicExperienceRepository`, `TouristExplorePage` | Feed em Hive compartilhado, busca/filtro locais, atualização e paginação por cursor de deslocamento | Campos completos, lookup por identidade, card acionável, rota de detalhe e preservação explícita da rolagem |
| `DashboardNetworkImage` | `Image.network` com fallback visual | Leitura persistente dos bytes públicos; cache em memória não garante imagem após reinício |
| `lib/main.dart`, `app_bootstrap.dart`, `session_transition.dart` | Restaura perfil em cache e inicializa serviços; troca autenticada espera ciclo anterior | `home` continua `LoginView`; adicionar entrada pública de leitura sem abrir painel privado |
| `ios/Runner/Info.plist`, manifesto Android | Descrições de câmera/galeria voltadas a artesanato e permissão de internet | Ajustar textos para ofertas; testar disponibilidade real em cada plataforma, sem presumir câmera no desktop |

Versões observadas no `pubspec.lock`: Hive CE 2.22.0, integração Flutter 2.5.0, image_picker 1.2.4 e HTTP 1.6.0. `api/composer.json` declara Laravel ^13.17 e Sanctum ^4.3; não se depende aqui de APIs novas dessas bibliotecas. Não se adiciona dependência por antecipação.

`openspec list --specs` não encontrou specs principais. Foram lidos os deltas anteriores de cadastro, publicação, sincronização e catálogo público. Eles já exigem persistência, isolamento e consulta offline, mas não contratam o novo detalhe. A implementação usa paginação por deslocamento, não um log incremental de alterações: não assumir que o cursor atual garante captura automática de toda alteração remota.

### Referência visual

Foram lidos `prototype/bolt-react/src/screens/DetailScreen.tsx` e `CatalogScreen.tsx`; o link `https://bolt.new/p/70841106` não pôde ser consultado pela ferramenta web. Reaproveitar imagem de destaque, hierarquia título/preço, comunidade, blocos de atributos, identificação do prestador e barra inferior. O protótipo cria voucher aleatório, usa data/horário e dois adultos fixos e multiplica o preço por dois: essas ações não entram no Flutter. Notas, avaliações, selos, avatar de exemplo e promessa de repasse financeiro também ficam de fora.

## Goals / Non-Goals

**Goals:** transportar a mesma informação desde o formulário até o detalhe público; preservar trabalho offline e dados antigos; reutilizar os serviços e repositórios atuais; evitar duas fontes divergentes para preço e capa; tornar a consulta pública independente de autenticação remota.

**Non-Goals:** substituir arquitetura de sincronização, introduzir banco ou pacote de cache novo, criar reserva/pagamento, GPS real, fluxo completo de resolução visual de conflitos ou retomada offline de sessões privadas. A nova entrada offline dá acesso somente a informações públicas.

## Decisions

### 1. Apresentação compartilhada, operação específica

Adicionar às quatro entidades `public_title` (string até 255), `offer_description` (texto até 10000), `community` (string até 255), `price_unit` (código), `presentation_version` (inteiro, inicialmente 1 para o formulário novo) e vínculo de capa. No Dart, um objeto de valor compartilhado pode agrupar esses campos; manter mapas de armazenamento compatíveis e as entidades atuais. Preferir isso a uma quinta tabela de ofertas ou uma entidade operacional universal, que exigiria reescrever repositórios e autorização.

| Categoria/API | Fonte única do preço | Unidade armazenada → rótulo | Dados operacionais preservados / públicos no detalhe |
| --- | --- | --- | --- |
| `boat-trips` / `boats` | `price_per_seat`, existente | `seat` → por assento | embarcação, origem, destino, partida, capacidade; ocupação continua privada, disponibilidade pública agregada já existente |
| `trails` / `trails` | `price`, novo decimal(10,2) anulável | `person` → por pessoa | nome, nível, duração, máximo de pessoas; coordenadas ficam no catálogo próprio |
| `crafts` / `crafts` | `price`, existente | `piece` → por peça | nome, matéria-prima, quantidade; preservar `photo_path` como compatibilidade |
| `meals` / `food` | `price`, existente | `portion` → por porção | prato, tipo, janela e máximo de porções; contador privado preservado, resumo público continua agregado |

Unidade é explícita e fixa por categoria nesta mudança, apresentada como campo identificado no formulário. Não permitir que `price_per_seat` passe a significar preço por embarcação. Unidades alternativas exigiriam rever cálculos e painéis e não são necessárias para este escopo. BRL é a moeda; novo cadastro exige valor finito, maior que zero, máximo 99999999,99 e até duas casas decimais, com vírgula ou ponto normalizados. Texto é aparado; espaços não satisfazem obrigatoriedade. Conteúdo é texto simples.

Título público é independente do nome operacional, inicialmente sugerido a partir dele e editável. A descrição da oferta nunca copia `service_description`. Capa é opcional para preservar o cadastro sem fotografia já aceito; todas as categorias têm fallback. Formulários reutilizados recebem um item existente para completar dados, conservando UUID, autoria, versão, contadores e campos específicos. Não criar um segundo fluxo de cadastro paralelo.

### 2. Compatibilidade explícita de contratos e dados

Colunas novas são anuláveis no banco. A validação de payload com `presentation_version: 1` exige os novos campos textuais, unidade correspondente e preço de trilha. `presentation_version` é um discriminador de contrato, não uma autorização. Payload antigo sem o discriminador continua aceito com as regras anteriores, inclusive filas antigas. Omitir um campo novo em PATCH significa conservá-lo; não aceitar downgrade do discriminador nem limpar apresentação existente pelo envio de `null`/vazio legado. Um payload enriquecido inválido retorna 422 por campo; não deve cair silenciosamente no contrato antigo.

Títulos legados: rota origem → destino para barco, `name` para trilha/artesanato e `dish_name` para refeição; na ausência desses dados, “Oferta sem título”. Descrição e comunidade ausentes ficam nulas com rótulos explícitos na UI. Trilha antiga conserva `price: null`, nunca zero. Unidades podem ser derivadas da categoria com segurança. Não inferir comunidade de GPS nem promover coordenadas simuladas existentes. Não alterar a elegibilidade de ofertas antigas publicadas por estarem incompletas.

### 2.1. Identidade pública própria — decisão após leitura do artigo

O artigo do projeto (versão final v2, Quadros 2 e 3, pp. 12–13, e seção 3.5, pp. 17–18) prevê consulta offline (RF06), operações locais para envio posterior (RF08), sincronização assíncrona (RNF03) e proteção de dados (RNF04). Não determina UUIDs nem o formato de identificadores. A escolha a seguir é uma decisão técnica compatível com esses requisitos; UUID não substitui autorização nem comprova conformidade com a LGPD.

A Figura 2 (p. 15), inspecionada visualmente, representa `int id` nas entidades do domínio. Esses IDs internos permanecem no banco; acrescentar a referência pública não exige substituir as chaves primárias do modelo.

Adicionar `public_uuid` gerado pelo servidor, único em cada tabela de categoria e imutável. O identificador público será `tipo:public_uuid`; manter `client_uuid` e sua unicidade por dono nas rotas privadas. Isso separa a referência pública do protocolo de sincronização e evita colisões entre contas sem depender de IDs sequenciais internos do banco. Requisições privadas não podem definir ou alterar o UUID público.

Uma nova migração preenche registros existentes com UUIDs públicos próprios sem mudar os UUIDs privados, versões ou operações pendentes. A projeção pública passa a indicar `identity_version: 2` e inclui `legacy_id` somente como referência de reconciliação do cache anterior. O app continua lendo o conteúdo antigo offline; quando recebe projeção nova, remove a entrada legada correspondente e grava a identidade canônica. Em colisão antiga, não tenta atribuir a entrada antiga a um dono nem usa o alias para buscar mídia: cada oferta sincronizada recebe sua própria chave. A rota de capa resolve primeiro a oferta pelo UUID público, depois verifica vínculo, dono e UUID de mídia.

RF03 fica reservado à integração futura: uma reserva deverá referenciar a identidade pública estável e passar por autorização e validação próprias. O artigo descreve RF03 como previsto, sem autorizar ampliar o escopo desta mudança.

### 3. Contratos de API

Reutilizar nomes de tipos e categorias existentes; não mudar o envelope nem o significado de `client_uuid`.

| Operação | Contrato proposto |
| --- | --- |
| `POST /api/me/catalog/{type}` | Campos operacionais atuais + `presentation_version: 1`, `public_title`, `offer_description`, `community`, `price_unit`; `price` em trilha. Capa é enviada depois. `client_uuid` UUID, dono obtido do token. 201 criação, 200 repetição do mesmo dono/UUID. |
| `PATCH /api/me/catalog/{type}/{clientUuid}` | Mesmo conteúdo + `version` conhecido. 200 canônico, 409 com `current` para versão divergente; preserva omissões do contrato antigo. |
| `GET /api/me/catalog/{type}` | Mesmo envelope `data`/`next_cursor`; cada `CatalogItemResource.data` inclui os novos campos, `cover_media_uuid` e `cover_url`, sem bytes nem caminhos de disco. |
| `POST /api/me/catalog/{type}/{clientUuid}/media` | Multipart atual `client_uuid` da mídia e `file`; contrato novo acrescenta `role=cover` e `item_version`. Imagem raster JPEG/PNG/WebP até 5120 KiB, validada por conteúdo. Capa só vincula a item do mesmo dono/categoria. |
| Resposta de mídia | Preservar `id`, `client_uuid`, `url`, `mime_type`, `byte_size`, `version`; acrescentar `item` com representação canônica completa do catálogo. 201 primeiro upload, 200 reenvio, 409 conflito de versão/vínculo, 422 arquivo/campos inválidos. |
| `GET /api/experiences` | Manter `category`, `query`, `cursor`, `per_page`, `data`/`next_cursor` e campos atuais. Usar IDs `tipo:public_uuid`, `identity_version: 2` e `legacy_id` para reconciliação. Acrescentar `projection_schema_version: 1`, `community`, `provider_role`, `provider_verified`, `details`, `image_revision`. `description` passa a ser exclusivamente a descrição da oferta, nula se ausente. |
| `GET /api/experiences/{publicId}/cover/{mediaUuid}` | Novo acesso binário controlado à capa, não endpoint de detalhe JSON. Sem token: somente capa atual de oferta publicada e prestador verificado. Com token do dono: permite obter sua capa atual mesmo sem publicação. Responde 404 sem revelar existência quando não autorizado, tipo/UUID inválido ou associação incorreta. |

Requests privados mantêm Sanctum, policies por categoria e consulta restrita ao dono; tipo inexistente/registro alheio retorna 404, perfil incompatível 403 e token ausente/inválido 401, respeitando o fluxo atual. Arquivos, caminhos locais, `owner_user_id` e metadados de fila não entram no payload público. Recursos públicos usam lista explícita de campos; `provider_name` vem do nome do usuário, `provider_role` do perfil e `provider_verified` da verificação real. Não há avatar público disponível: usar ícone neutro. Não reutilizar o DTO autenticado, que contém e-mail.

`details` contém apenas:

- Barco: `boat_name`, `origin`, `destination`, `departure_time`, `max_capacity`.
- Trilha: `name`, `level`, `duration`, `max_people`.
- Artesanato: `name`, `raw_material`, `quantity`.
- Refeição: `meal_type`, `dish_name`, `time_window`, `max_portions`.

O feed contém todo o detalhe para eliminar dependência de rede ao tocar no card. O preço público mantém o campo `price` numérico ou nulo e `price_unit` textual compatível com os consumidores atuais; o código de unidade fica no catálogo próprio. `updated_at` público considera alterações relevantes do item, capa e identidade pública do prestador. `image_revision` usa o UUID imutável da capa atual; descrição e comunidade nulas são representadas explicitamente. A data de sincronização no dispositivo é `cached_at`, local, distinta da data de alteração do servidor.

### 4. Mídia generalizada com vínculo canônico

Extrair a interface de seleção de `CraftPhotoPicker` para componente reutilizável mantendo injeção em testes, câmera/galeria, prévia e recuperação Android. Preservar bytes retornados, detectar formato real e produzir nome/extensão multipart compatíveis: o cliente atual força `.jpg` para qualquer conteúdo. Validar tamanho e formato antes da confirmação local e novamente na API. Cancelar não apaga imagem anterior; indisponibilidade da câmera oferece galeria. Atualizar as descrições iOS para ofertas.

Criar `catalog_images` para bytes privados, com chave `owner:type:item:mediaUuid`; manter referência local separada de `cover_url` e `cover_media_uuid` confirmados. Generalizar `CraftImageRepository` mantendo leitura compatível de `hive://craft-images/...`. Upload não substitui a única referência local por URL: isso hoje impediria reler bytes de artesanato após o envio.

No servidor, adicionar `cover_media_id` anulável às quatro tabelas, referenciando `catalog_media`. A referência somente é resolvida com o mesmo dono/tipo/UUID de item. O upload novo armazena em disco privado existente (`local`), com caminho contendo dono e UUID da mídia; a URL de leitura é a rota controlada descrita acima. Preferir isso a publicar todas as imagens indiscriminadamente em `storage/app/public`, inclusive imagens de itens ainda não elegíveis. Conteúdo público já baixado não pode ser revogado de aparelhos offline, mas novos downloads respeitam a elegibilidade.

Dentro de uma transação, serializar a atualização do item e o vínculo da capa: conferir `item_version`, criar mídia, trocar `cover_media_id`, incrementar a versão e atualizar timestamp. Em falha, remover apenas arquivo recém-criado sem vínculo. Conferir mídia idempotente existente **antes** de rejeitar versão antiga: mesma conta/tipo/item retorna a mídia existente e o item canônico atual sem reativar capa antiga; vínculo diferente retorna 409. UUID de mídia identifica bytes imutáveis; trocar capa exige UUID novo. O índice único atual por dono/UUID e a transação devem tratar também reenvios simultâneos sem duplicar arquivo.

Compatibilidade: upload antigo sem `role`/`item_version` continua aceito; em artesanato, preenche a referência de compatibilidade e pode estabelecer a capa se o item ainda não tiver capa do contrato novo. Nunca substitui uma capa nova por uma repetição antiga. `photo_path` retornado ao dono e imagem pública são URLs de leitura, não caminhos privados. Apenas arquivos legados gerenciados e comprovadamente vinculados em `catalog_media` serão migrados; caminhos externos ou não verificáveis não são importados nem baixados automaticamente.

### 5. Persistência recuperável e dependência da fila

Reaproveitar `OfflineCatalogRepository`, `pending_media`, `sync_outbox` e os tipos `upsertCatalog`/`uploadMedia`. Hoje há compensação separada para catálogo/fila e mídia/fila, mas não uma confirmação única entre essas operações. Introduzir um registro de intenção recuperável em `sync_meta`: identidade/dono, revisão local, dados e referência aos bytes preparados; marcar confirmado somente após persistir registro, bytes e fila. Recuperação no bootstrap conclui etapas idempotentes ou restaura o estado anterior. Não anunciar atomicidade entre boxes Hive. Cliques repetidos e retomada usam o mesmo UUID.

Upload tem dependência explícita do upsert da revisão correspondente. Se criação falha, fica em backoff ou conflito, não enviar a mídia apenas porque vem depois na ordenação da fila. `SyncDispatcher` usa a versão canônica confirmada na requisição de upload. Retomar operações interrompidas em `syncing` para pending na recuperação, sob o dono original. Erro 422 conserva dados e aponta correção no formulário; 401 conserva fila para sessão autenticada apropriada; falha de rede usa o backoff existente.

No ACK, comparar revisão/snapshot enviado com o local atual: mesclar identidade e versão confirmadas sem apagar edição ou capa nova enfileirada durante a requisição. Se um POST repetido devolve registro anterior, reconciliar e enfileirar PATCH com a versão recebida para os valores locais ainda não enviados. Aplicar canônico de upload nas quatro categorias; remover só a operação confirmada, não sua sucessora. Antes de ler bytes ou enviar qualquer operação, validar dono da sessão/operação/mídia e geração de sessão. Reutilizar a espera de ciclo e controle de geração existentes; o acesso público offline não aciona o dispatcher.

### 6. Cache público durável e atualização

Estender `PublicExperience` e repositório público com os novos campos e lookup por ID. O box `public_experiences` continua compartilhável, pois contém somente a projeção permitida. Nunca buscar um detalhe no box privado de um prestador, mesmo quando estiver no mesmo aparelho.

Adicionar `public_experience_images` para bytes públicos, chave `publicId:imageRevision`. Gravar texto primeiro e baixar capa por HTTP sem credenciais privadas no fluxo público, com timeout, limite de 5 MiB, formato validado e origem da API permitida. URL relativa é normalizada pela origem configurada. Falhas de imagem são independentes da confirmação do texto e serão tentadas novamente no próximo ciclo. Não baixar automaticamente URLs legadas arbitrárias. Card/detalhe resolvem bytes persistidos; se faltarem, exibem fallback local. Nova capa só substitui a referência visual quando corresponde à revisão atual; não exibir capa antiga como se fosse nova.

O orçamento inicial é de 50 MiB para imagens públicas. Antes de excedê-lo, interromper novos downloads e usar fallback; não expulsar silenciosamente capas salvas durante a consulta. Trocas de revisão podem limpar bytes públicos sem referência. Bytes privados e mídia pendente nunca são removidos por limpeza do cache público. Com limite atingido, texto continua sincronizando e a UI não promete imagem disponível offline.

Conservar paginação atual e deduplicar por identidade. Acrescentar distinção entre atualizar a primeira página (reiniciar cursor e reler versões mais novas) e carregar próxima página (avançar cursor), pois usar sempre o cursor salvo pode não revisitar uma oferta atualizada. Busca/filtros locais continuam sobre o conteúdo baixado; não prometer sincronização incremental completa. Aplicar somente projeção com `updated_at` igual ou posterior ao salvo, sem regressão por resposta atrasada. No boot/retorno de rede a atualização pode ser iniciada pelos mecanismos existentes, sem bloquear consulta.

### 7. Navegação, UI e integração futura

Usar `Navigator.push`/`pop` com identidade pública e DTO salvo, preservando a instância de `TouristExplorePage`, busca e filtros. Usar `ScrollController`/chave estável para manter posição, lista e páginas carregadas; não recarregar nem substituir o catálogo ao retornar. O detalhe consulta somente o repositório público; ID inexistente produz estado de ausência com retorno. Atualizações de cache não mudam a identidade selecionada.

Criar a página na área `presentation/experience/views`, com hero, categoria/comunidade, título, preço/unidade, descrição integral, atributos específicos e identificação pública real. A barra inferior usa `SafeArea`, espaço no conteúdo para não ocultar texto, largura responsiva e preço **unitário**, inclusive “Preço não informado”. Formatação BRL consistente no card/detalhe, acessibilidade para imagens, voltar e botão; validar título longo, texto ampliado e tela pequena.

O handler de “Agendar Experiência Direta” recebe uma referência imutável com `publicId` e categoria, sem data/quantidade. Nesta versão o handler padrão apenas exibe “Agendamento ainda não disponível. Nenhuma reserva foi criada.” online e offline, sem side effects nem persistência de intenção. O futuro RF03 poderá substituí-lo por autenticação, seleção e validação remota próprias. Nenhum endpoint ou DTO de reserva é inventado agora.

Em `LoginView`, disponibilizar “Consultar catálogo salvo” quando houver projeção pública local; abrir a área de catálogo/detalhe em modo de leitura e com retorno ao login. Não recuperar a identidade privada de um perfil pelo simples acesso público, nem disparar retry de operações privadas. Sem cache, mostrar ausência de conteúdo salvo. Isso resolve o acesso público após reinício sem redefinir autenticação offline de prestadores.

### 8. Verificações e critérios de conclusão

Os cenários das duas specs são os critérios de aceitação. Esta matriz distingue a base de testes existente da ampliação necessária:

| Verificação | Base existente inspecionada | Ampliar e comprovar |
| --- | --- | --- |
| Cadastro e feedback | `test/presentation/provider/views/catalog_forms_test.dart`, testes de controller e widgets de formulário | Obrigatórios nas quatro categorias; preço trilha; descrição independente; câmera/galeria/prévia/cancelamento/permissão; edição de legado; falha parcial e duplo envio |
| Persistência e migração | `test/data/local/local_database_test.dart`, `offline_sync_repositories_test.dart`, testes de modelos | v1→v2→v3 e v2→v3; rodar migração duas vezes e interromper/retomar; bytes, autoria, filas e revisões após fechar/abrir; quarentena intacta |
| Contratos e autorização | `api/tests/Feature/CatalogSchemaTest.php`, `CatalogAuthorizationTest.php`, `PublicExperienceTest.php` | Migração aditiva com dados anteriores; matriz quatro tipos; antigo/novo payload; 422/409; campos permitidos/privados; mídia por dono; arquivo inválido/grande; download público condicionado |
| Transporte e sincronização | `remote_catalog_api_test.dart`, `sync_dispatcher_test.dart`, `sync_puller_test.dart`, `sync_coordinator_test.dart` | Multipart formato real, ordem dependente, falha antes do upload, reenvio/resposta perdida, troca de capa, ACK atrasado, revisão local concorrente, sessão trocada, cursor de refresh e imagens persistentes |
| Consulta e navegação | `test/presentation/experience/views/tourist_explore_page_test.dart` | Toque/ID correto, detalhe por categoria, dados ausentes, volta por UI/sistema com busca/filtro/scroll/páginas, conteúdo longo e barra acessível |
| Ponta a ponta | `test/integration/offline_first_isolated_profiles_test.dart` usa remoto fake e diretórios separados | Ampliar para quatro categorias com capa/detalhe, reabrir cache offline; complementar ensaio em dois dispositivos/emuladores com API e arquivos reais |

Na implementação, executar testes Flutter direcionados aos modelos, migração, repositórios, serviços, formulários e telas alteradas; análise estática Flutter; testes PHPUnit direcionados aos três grupos de catálogo e novos testes de mídia/migração. Rodar Pint se houver PHP alterado. Fazer ensaio real: cadastrar offline com dados identificáveis por categoria → reiniciar → reconectar/upload → sincronizar em conta/dispositivo turista → abrir detalhe → cortar rede → voltar e reabrir → reiniciar e usar catálogo salvo. Conferir imagem/texto reais, ausência de privados e que tocar no botão não altera registro algum. Testes com fake não substituem a validação real de câmera e URL alcançável pelo aparelho.

## Risks / Trade-offs

- [Dados antigos incompletos] → Preservar publicação e distinguir ausência de gratuidade, localização e descrição real; permitir complemento pelo dono.
- [Convivência com clientes antigos] → Discriminador opt-in, omissões preservadas, nunca downgrade; testes cruzando contrato antigo com oferta enriquecida.
- [Múltiplas gravações Hive interrompidas] → Intenção recuperável e revisão local, confirmadas apenas depois das gravações necessárias; testes por ponto de falha.
- [Imagens ocupam espaço ou falham] → Limite por arquivo e orçamento público explícitos, persistência de texto independente, fallback; não remover mídia pendente.
- [URL local incorreta no celular] → Usar origem configurada e validar rota binária acessível do dispositivo; não hardcode de localhost nem URL do protótipo.
- [Arquivos públicos legados] → Migração controlada para armazenamento privado e URLs autorizadas; caches já baixados não podem ser revogados offline.
- [Disponibilidade desatualizada] → Exibir data da sincronização e aviso; capacidade/estoque/porções não equivalem a uma reserva confirmada.
- [Cursor por deslocamento] → Refresh começa na primeira página, merge por ID/data e teste de alteração de uma oferta já salva; substituição por protocolo incremental fica fora desta mudança.
- [Sobreposição com mudanças OpenSpec não arquivadas] → Manter deltas anteriores intactos; no futuro arquivamento, conferir inventário de specs para evitar duplicação de responsabilidades.

## Migration Plan

1. Fazer backup do banco e arquivos gerenciados e preparar rollout API antes do app. Não executar migrações ou backfills durante esta proposta.
2. Criar nova migração Laravel adicionando campos anuláveis, `trails.price` decimal(10,2), `cover_media_id` com índice/vínculo e discriminador. Não editar a migração original, remover colunas nem obrigar preenchimento artificial. Derivar apenas unidades conhecidas; manter descrição/localidade/preço de trilha desconhecidos.
3. Publicar API com contratos antigo/novo. Backfill de mídia é uma operação separada e retomável: associar `catalog_media` comprovadamente pertencente à oferta; em artesanato usar a mídia cujo caminho corresponde à capa atual, sem escolher uma foto arbitrária. Copiar arquivo para disco privado, validar cópia e vínculo, habilitar nova URL e só então retirar o arquivo gerenciado do disco público. Conservar original enquanto houver falha; não varrer/apagar arquivos não relacionados. Inventariar referências não resolvidas e usar fallback em vez de fabricar imagem.
4. No app, migrar Hive para schema 3 em etapas idempotentes, marcando versão apenas ao fim. Executar primeiro a quarentena v2 para bases v1. Migrar imagens de artesanato com dono verificável para chaves genéricas sem apagar os bytes antigos prematuramente; preservar `pending_media`, UUIDs e payloads antigos. Não inserir o discriminador novo em filas incompletas.
5. Mapas antigos são lidos tolerando campos ausentes. Projeções públicas antigas sem `projection_schema_version` mantêm ID/título/preço, mas sua antiga `description` não é assumida como descrição da oferta; tratá-la como ausência no novo detalhe até refresh. Não promover dados do perfil para preencher a migração. Marcar cache com data conhecida, ou “Data de sincronização não disponível”.
6. Recuperar intenções/estados `syncing`, atualizar a primeira página pública e baixar capas quando possível; só depois novas confirmações usam `presentation_version: 1`. Validar migração/reabertura e convivência com clientes anteriores em banco de teste populado.
7. Reversão operacional: desativar telas/handler novos e manter API compatível e colunas/arquivos. Aplicativo antigo pode não abrir schema Hive 3; não prometer downgrade binário. Restaurar backup local somente com preservação do trabalho pendente. `down` destrutivo de colunas novas não é estratégia de rollback em produção após usuários salvarem dados; qualquer remoção exige exportação e janela específica.
