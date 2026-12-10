# Design

## Context

Veja `proposal.md` para motivação e escopo. Esta é uma proposta, sem implementação ou execução dos testes futuros.

### Evidência do artigo e limites

Referência: `C:\Users\eduar\Downloads\Artigo - Banzeiro Tour (final v2).pdf`, 30 páginas, texto extraído e páginas relevantes inspecionadas visualmente.

| Referência | Constatação | Consequência para a proposta |
| --- | --- | --- |
| Quadro 2, p. 12 | RF03 exige reserva, confirmação e voucher; RF05 exige avaliações/comentários; RF09 prevê missões culturais/ambientais e progressão | São requisitos planejados; o artigo não define estados, endpoints, notas, prazos nem catálogo fechado de missões |
| Quadro 4, pp. 19-20 | RF03/RF05 previstos; RF09 parcial e representado em protótipo | Telas e receptividade não comprovam execução desses fluxos |
| Seção 2.4, pp. 6-7; seção 4.1, p. 19 | História, preservação, conhecimentos comunitários e valorização de serviços/produtos; evitar progressão exclusivamente por recompensas | Missões propostas abaixo incluem aprendizagem e cuidado ambiental, sem exigir compra |
| RF06/RF08, p. 12; RNF03, p. 13; seção 3.5, pp. 17-18 | Consulta local e sincronização das operações suportadas; Flutter/Hive CE e API Laravel | Reutilizar a base existente, sem prometer validação distribuída offline |
| Quadro 4 e discussão, p. 20 | Sincronização e funcionamento em campo sem verificação confirmada no artigo | Exigir ensaio real nesta entrega futura; não inferir cobertura pelo artigo |

RF04 permanece v2 por determinação do pedido. RF03 não terá condição financeira. Os nomes de missões, regras operacionais, capacidade por sessão, prazos, escalas e níveis deste desenho são **decisões propostas**, não transcrições do artigo.

### Base observada no workspace em 10/12/2026

| Área / evidência | Reaproveitamento e lacuna |
| --- | --- |
| `lib/presentation/experience/views/experience_detail_page.dart` | Detalhe por `publicId`, preço/unidade, atributos de categoria, capa persistida, aviso de cache e callback `onSchedule`; padrão atual apenas mostra indisponibilidade |
| `lib/domain/offline_sync/offline_models.dart` e `api/app/Http/Resources/PublicExperienceResource.php` | Identidade pública `tipo:public_uuid`/`identity_version: 2`; UUID privado por conta separado; projeção pública sem contatos privados. Não usar título ou `client_uuid` isolado para reservar |
| `catalog_image_repositories.dart`, `locality_repository.dart`, `OfferPresentationFields` e migrações de 09/12 | Capas nas quatro categorias, cache de bytes, localidade estável/hierarquia, compatibilidade textual legada. Preservar IDs, revisões, arquivos e vínculos |
| `TouristHomePage` / `TouristProfilePage` | Explorar/Perfil reais e preservação de contexto; Vouchers/Selos mostram “— / Em breve”; Passaporte/Vouchers indisponíveis. Experiências conta ofertas disponíveis no cache, não participações |
| `guide_panel_page.dart` | “Liberar Selo no Passaporte Verde” chama indisponibilidade; agenda deriva de trilha, sem reservas datadas |
| `trail_form_page.dart::_captureGps` | Coordenadas fixas após espera; não é localização real nem evidência de presença |
| `LocalDatabase` | Schema Hive 4, caixas de catálogo/perfil/feed/mídia/localidades/outbox; journal `catalog_intent:` com recuperação e retorno de `syncing` a `pending` |
| `SyncDispatcher`, `SyncPuller`, `SyncCoordinator`, `AuthSession` | Backoff, conflito, leitura local, geração de sessão e bloqueio após logout. Operações tipadas apenas `upsertCatalog`/`uploadMedia`; parser de recurso desconhecido cai em barco: novos comandos NÃO podem passar por esse fallback |
| `api/routes/api.php`, policies, models e migração `create_remote_catalog_tables` | Sanctum, `/me`, catálogo próprio, feed e mídia/localidades. Não há rotas/modelos operacionais de reserva, voucher, avaliação ou missão. `current_booked` e `reserved_portions` são campos de catálogo editáveis, sem ledger de reserva por data |
| `CatalogConcurrentCoverTest`, testes Flutter de sync/logout/detalhe e integração | Padrões de teste de duas escritas reais, recuperação, autorização e contas isoladas reaproveitáveis; não provam os novos domínios |

O workspace contém alterações anteriores, inclusive não versionadas; nenhuma será revertida, reorganizada ou tratada como entregue só por existir. A inspeção foi de fonte, contratos, testes e relatórios; não houve nova execução dos testes da aplicação.

### Relação com mudanças existentes

Não há specs principais em `openspec/specs/`. `offline-first-public-catalog` sustenta feed, identidade e sync; `add-offline-provider-catalogs` sustenta categorias e formulários; `add-tourist-explore-and-provider-panels` sustenta painéis. Seus relatos antigos não descrevem necessariamente o estado atual da fonte.

`enriquecer-ofertas-e-detalhamento-turista` tem 39/42 tarefas assinaladas; ensaios reais/rollout e uma revisão de acessibilidade continuam pendentes. Seu requisito de ação provisória será sucedido pela integração RF03. `adicionar-perfil-turista-e-localidades-turisticas` tem 35/35 e relatório de testes, mas os indicadores de voucher/selo são deliberadamente futuros. Este desenho sucede esses placeholders e conserva contagem de catálogo e navegação.

`auto-verify-provider-registrations` propõe homologação automática, observada em `ProviderProfile.verified=true`, embora o artigo preveja verificação anterior à publicação e o README da API ainda descreva pendência. Não mudar o cadastro nem alegar verificação externa: respeitar a autorização por dono e a elegibilidade de publicação vigente. Esse estado não autoriza um prestador a validar experiência de outro. `fix-mobile-login` e demais tarefas em aberto não entram neste escopo. Na consolidação futura, reconciliar os deltas sobrepostos por ordem de evolução, sem apagar suas garantias de compatibilidade.

## Goals / Non-Goals

**Goals:** fonte de verdade transacional no servidor para capacidade e consumo; leitura local imediata dos dados recebidos; comandos recuperáveis e rastreáveis; vínculo verificável reserva → voucher → realização → avaliação/selos; mudança aditiva adequada à escala acadêmica.

**Non-Goals:** reservas de produtos, assentos nominativos, contas dos acompanhantes, fracionamento de realização de um grupo, remarcação de reserva, recursos compartilhados complexos entre prestadores, validação offline de entrada, administração/moderação ampla, transferência de voucher, compra obrigatória para missões e promessa de criptografia/conformidade não demonstrada. Remarcar nesta versão significa cancelar conforme regras e fazer nova solicitação.

## Decisions

### 1. Sessões explícitas e unidades próprias por categoria

| Oferta existente | Sessão proposta | Quantidade da reserva | Regra de capacidade |
| --- | --- | --- | --- |
| `boat-trips` / categoria pública `boats` | Data + partida e fim informados pelo barqueiro | `participants`, 1..capacidade | 1 assento por participante; limite da sessão ≤ `max_capacity` |
| `trails` / `trails` | Data + início/fim da vivência informados pelo guia | `participants`, 1..capacidade | Pessoas por sessão ≤ `max_people`; texto de duração não é convertido automaticamente em fim |
| `meals` / `food` | Data + janela de atendimento explícita pela cozinheira | `participants` e `portions`; ambos positivos, podem diferir | Apenas `portions` consome capacidade ≤ `max_portions`; não inferir assentos de restaurante nem reduzir porção a passageiro |
| `crafts` / `crafts` | Sem agendamento nesta entrega | Não aplicável | `quantity` permanece estoque de peças; detalhe explica que agendamento não se aplica |

Sessões têm início/fim absolutos em UTC e `timezone=America/Manaus`, apresentados no fuso da experiência, independente do aparelho. Rejeitar início passado, fim anterior/igual e capacidade inválida. Prestador abre/fecha sessões online. Não gerar datas recorrentes de textos como `departure_time` ou `time_window`: podem sugerir preenchimento, exigindo confirmação explícita. Ofertas legadas sem sessão mostram ausência de agenda e permanecem consultáveis.

Para barcos/trilhas, impedir sessões sobrepostas do mesmo prestador, inclusive em ofertas distintas, serializando a criação/edição por prestador. É uma restrição conservadora até haver modelagem de embarcações/equipes compartilhadas. Refeições têm quota por oferta/janela, sem controle de mesas/cozinha global. Publicação de uma oferta e abertura de sessão são atos separados. Oferta não publicada ou prestador não elegível bloqueiam novas solicitações; reservas já confirmadas mantêm histórico e direito de uso, salvo cancelamento explícito.

Sessão sem reservas pode ser editada; com qualquer reserva aceita pelo servidor, datas, oferta e unidade tornam-se imutáveis. Capacidade só muda por comando versionado, dentro do limite da oferta e nunca abaixo da quantidade já alocada. Fechar sessão bloqueia novas solicitações, sem cancelar reservas existentes. Mudança de limite do catálogo não redimensiona sessões automaticamente: capacidade efetiva para novas alocações é `min(capacidade da sessão, limite atual da oferta)`; se cair abaixo das alocações, preservar reservas e bloquear novas até regularização. Os contadores legados não entram no cálculo e não são reescritos pelo fluxo novo.

Alternativa de reservar diretamente dos contadores do catálogo rejeitada: não distinguem dias, grupos ou origem manual, e estoque de artesanato tem outra semântica.

### 2. Reserva, capacidade e estados

Uma reserva pertence ao titular turista e a uma sessão de uma oferta de um prestador. Grupo gera um voucher e uma participação elegível para o titular, independente do número de acompanhantes. Não coletar documentos ou criar identidades dos acompanhantes.

Estados locais `draft`, `pending_sync`, `conflict` e `failed` descrevem envio, não são estados de negócio no servidor. Pedido aceito pelo servidor entra em `requested` e retém quantidade até `hold_expires_at = min(created_at + 24 horas, starts_at)`. Não aceitar pedido no início ou depois. Expiração ocorre em leituras/comandos transacionais e rotina periódica, sem depender da rotina para liberar vaga. Confirmação antes do prazo troca retenção por alocação definitiva na mesma transação; não consome duas vezes.

| Estado de origem | Comando / ator / condição | Destino | Efeito |
| --- | --- | --- | --- |
| inexistente | solicitar / turista / sessão aberta e capacidade suficiente | `requested` | Retém unidades; snapshot da oferta/prestador/localidade/preço informativo |
| `requested` | confirmar / dono / antes do vencimento | `confirmed` | Emite voucher `issued` atomicamente |
| `requested` | recusar / dono / antes do vencimento | `rejected` | Libera retenção |
| `requested` | cancelar / titular / antes do vencimento | `cancelled` | Libera retenção |
| `requested` | relógio do servidor ≥ vencimento | `expired` | Libera retenção, sem voucher |
| `confirmed` | cancelar / titular ou dono / antes do início, voucher não usado | `cancelled` | Libera unidades e revoga voucher; motivo obrigatório para dono |
| `confirmed` | consumir voucher / dono / dentro da janela | `in_progress` | Voucher `used`; não libera unidades |
| `confirmed` | fim + 2 horas, sem consumo | `no_show` | Voucher `expired`; preserva alocação histórica |
| `in_progress` | registrar realização / dono / após fim da sessão | `completed` | Cria evento único de realização; não reativa voucher |

Estados finais não reabrem; `completed` é imutável. Rejeição/cancelamento/expiração nunca elegem avaliações nem conclusão automática de missão. Não permitir cancelamento de confirmada a partir do início nem cancelamento de `in_progress`; ausência não cria realização. `in_progress` pode ficar aguardando atestado do prestador, visível ao turista; sem conclusão inferida pelo relógio. Atendimento parcial do grupo não gera participações separadas nesta versão.

Invariante: soma de quantidades em `requested` ainda válidas, `confirmed`, `in_progress`, `completed` e `no_show` ≤ capacidade alocável no momento de aceitar cada pedido. Estados históricos não retornam vagas de uma sessão passada; cada sessão futura tem quota independente. Recusa/cancelamento/expiração de pedido removem sua contribuição uma única vez. Somar reservas canônicas evita contador derivado divergente. Transações serializam pela sessão; criação, liberação, confirmação, consumo e conclusão verificam estado e versão no mesmo bloqueio. Uma reserva ativa por `(tourist_user_id, session_id)` (inclui `requested`, `confirmed`, `in_progress`, `completed`, `no_show`); após rejeitada/cancelada/expirada, nova tentativa usa novo UUID e nova consulta de disponibilidade.

PostgreSQL exige bloqueio de linha de sessão e, ao abrir agenda, de prestador. SQLite de desenvolvimento não garante essa serialização com mero `FOR UPDATE`: adquirir escritor antes das leituras de decisão, seguindo a experiência do controlador de mídia, com retries limitados de lock/busy. Não afirmar equivalência com teste em memória: concorrência será testada em arquivo e processos distintos e no banco alvo de implantação. Sem sucesso transacional, responder erro recuperável, sem confirmação.

Alternativas rejeitadas: confirmação automática offline (risco de excesso); pedidos ilimitados sem retenção (confusão de disponibilidade); retenção eterna (bloqueia a comunidade); pagamento como estado (RF04 fora da versão).

### 3. Voucher e realização são eventos distintos

Voucher 1:1 com reserva, emitido só na transação de confirmação; código aleatório imprevisível com pelo menos 128 bits de entropia, unicidade global e QR `banzeiro:v1:<codigo>`. QR não contém nome, token Sanctum, e-mail, coordenadas ou identificação privada. Guardar hash para busca e segredo cifrado no servidor para devolver o mesmo código em consulta autenticada; não registrar segredo em logs/URLs. Não tratar UUID público como autorização.

| Voucher | Transições autorizadas |
| --- | --- |
| inexistente | → `issued` junto de `requested → confirmed` |
| `issued` | → `used` por consumo online do dono entre início e fim + 2h; → `revoked` pelo cancelamento; → `expired` ao fim + 2h sem uso |
| `used`, `revoked`, `expired` | Finais; sem reemissão/reativação nesta entrega |

Consumo único é check-in, não realização automática. A mesma transação marca voucher usado e reserva `in_progress`. Comando separado de conclusão após fim informa `occurred_at` dentro do intervalo da sessão e atesta realização pelo dono; grava autor/data do servidor e `participation_completed` único por reserva. O titular só avalia após esse evento. O prestador pode concluir depois de voltar a ter rede; até a aceitação do servidor, participação fica pendente e não concede selos definitivos.

A janela de consumo é semiaberta: `starts_at <= server_time < ends_at + 2 horas`. No instante final o voucher não usado já está vencido. Testar os dois limites com o relógio do servidor, sem depender do horário do aparelho.

Validar código/QR sem rede é **bloqueado**, inclusive quando houver cache do voucher; mostrar “Conecte-se para validar; este voucher ainda não foi consumido”. Não enfileirar check-in aceito localmente, não liberar entrada automaticamente nem prometer proteção contra cópias offline. Se a resposta de consumo se perder, preservar o mesmo `operation_uuid` e consultar/repetir online: replay autorizado devolve resultado original; outra operação recebe conflito de uso. Cancelamento concorrente com consumo tem exatamente um vencedor pela transação, com versão canônica na resposta do perdedor.

Alternativa de lista de usados no aparelho rejeitada: duas instalações offline aceitam o mesmo QR. Consulta offline do documento continua útil, com última sincronização e aviso de que não comprova validade atual. Código manual substitui câmera em ambientes/plataformas sem captura.

### 4. Modelos, integridade e migrações aditivas

Nomes abaixo são propostos; manter convenções da API. Nenhuma tabela de catálogo, imagem, localidade, usuário ou fila será recriada.

| Modelo/tabela nova ou adição | Campos/relações e restrições essenciais |
| --- | --- |
| `ExperienceSession` / `experience_sessions` | UUID público; `provider_user_id` FK; exatamente uma FK entre `boat_trip_id`, `trail_id`, `meal_id`; `starts_at`, `ends_at`, fuso, `capacity`, `capacity_unit`, `status=open/closed`, `version`; CHECK de uma categoria, índices por oferta/início e dono/início |
| `Booking` / `bookings` | UUID público + `client_uuid`; FKs turista e sessão; prestador derivado da sessão, nunca aceito do cliente; `participants`, `portions?`, `allocated_units`, estado, `hold_expires_at`, `version`, datas/motivo/ator; snapshot de título, unidade, preço informativo, comunidade e localidade; UNIQUE turista/client_uuid e índice único condicional de participação ativa por sessão |
| `BookingTransition` / `booking_transitions` | Reserva, origem/destino, ator ou sistema, `operation_uuid`, horário do servidor, motivo; append-only, sem segredos |
| `Voucher` / `vouchers` | UUID, UNIQUE booking_id, hash único/código cifrado, estado, issued/used/revoked/expired_at, validador, `version`; sempre ligado ao dono/titular pela reserva |
| `ParticipationCompletion` / `participation_completions` | UNIQUE booking_id, prestador atestante, `occurred_at`, `recorded_at`, `operation_uuid`; evento durável consumido pelas missões |
| `Review` / `reviews` | UUID/client_uuid, UNIQUE booking_id (inclusive após exclusão), autor derivado da reserva, oferta e prestador derivados, nota inteira 1..5, comentário texto simples 1..2000, `version`, timestamps e `deleted_at` |
| `Mission` / `missions` | Código estável, versão de regra/conteúdo, título, descrição, objetivo, critério, modo de prova, papéis validadores, ativa, selo; seed idempotente por código, sem inventar progresso |
| `MissionClaim` / `mission_claims` | UUID, turista, missão e versão, oferta/contexto, prestador responsável, reserva concluída quando requerida, relato 1..1000, `submitted/approved/rejected`, motivo/ator/datas/version; FKs quando disponíveis e validação do vínculo de oferta |
| `StampGrant` / `stamp_grants` | Turista, missão, contexto/evento ou claim, regra aplicada, autor/sistema/data; UNIQUE turista/mission_id, UNIQUE referência de origem aplicável; append-only |
| `TouristPassport` / `tourist_passports` | UNIQUE turista; versão, quantidade de missões distintas concluídas, nível, updated_at; projeção reconstruível dos grants |
| `OperationReceipt` / `operation_receipts` | UNIQUE ator/operation_uuid; ação, hash do payload, recurso alvo, resultado e data; confirma replay sem repetir efeito |
| `TourismChange` / `tourism_changes` | Sequência monotônica, conta destinatária, tipo/ID, versão e projeção privada ou tombstone; índice conta/sequência; gravada na transação que altera o recurso |
| `provider_profiles.public_uuid` | UUID único atribuído também aos existentes, sem alterar `users.id`; identificação pública para avaliações agregadas de prestador |

FKs novas preservam histórico com restrição de remoção de oferta/sessão/contas referenciadas, em vez de cascade novo sobre participações. Não ampliar exclusão de conta neste escopo. Snapshots preservam contexto histórico mesmo se a oferta mudar. Claims de artesanato usam tipo + identidade pública resolvida pelo servidor para oferta do validador; não aceitam um `provider_user_id` arbitrário.

Missões automáticas são projetadas de eventos duráveis com chave de evento única. Processador reexecutável busca conclusões sem processamento e faz upsert de grant/progresso em transação; funciona sem infraestrutura de broker. Falha após conclusão não perde concessão, e reprocessamento não duplica. Claim aprovado, grant e projeção do Passaporte são atômicos. Armazenar a versão aplicada evita mudar conquistas quando o texto da missão mudar.

Alternativa de armazenar apenas contadores no perfil rejeitada: não explica a origem nem impede concessão duplicada. Um sistema de eventos genérico completo também é desproporcional; usar somente eventos de realização e recibos necessários.

### 5. Contratos da API

Seguir prefixo `/api` existente, Resources/Form Requests/policies e `auth:sanctum` para dados privados. Novas rotas são aditivas. Datas ISO-8601 UTC; envelopes de item `data`, listagens `data/next_cursor`; itens privados incluem `version`, `updated_at` e estado canônico. Não aceitar ator, estado, prestador ou nota agregada enviados pelo cliente.

| Método/rota proposta | Entrada e saída principais |
| --- | --- |
| `GET /experiences/{publicId}/sessions` | `from`, `to`, cursor; próximas sessões abertas e capacidade restante autoritativa, `server_time`; não lista turistas |
| `GET /me/sessions` | Agenda privada de sessões do dono, incluindo fechadas e sua versão |
| `POST /me/catalog/{type}/{clientUuid}/sessions` | `operation_uuid`, início/fim/fuso/capacidade; tipo somente barco/trilha/refeição; devolve sessão |
| `PATCH /me/sessions/{id}` | `operation_uuid`, `expected_version`, alterações permitidas de capacidade/abertura/datas; devolve canônico |
| `POST /me/bookings` | `operation_uuid`, `client_uuid`, `experience_public_id`, `session_id`, `participants`, `portions?`; resolve oferta e dono, valida associação; cria `requested`, retenção e snapshot |
| `GET /me/bookings` / `GET /me/bookings/{id}` | Turista vê próprias; prestador vê das próprias sessões, com dados mínimos do titular; filtros de estado/cursor |
| `POST /me/bookings/{id}/confirm` ou `/reject` ou `/cancel` | `operation_uuid`, `expected_version`, motivo quando exigido; retorna reserva, voucher quando cabível e disponibilidade atual |
| `GET /me/vouchers` / `GET /me/vouchers/{id}` | Titular consulta documento/código/QR, estado, sessão/prestador, última atualização; dono consulta documento operacional de sua reserva |
| `POST /me/vouchers/inspect` | Código/QR, sem mutação; somente responsável, responde contexto mínimo para conferir atendimento |
| `POST /me/voucher-redemptions` | `operation_uuid`, código, `expected_version` do voucher; consome e retorna voucher/reserva canônicos |
| `POST /me/bookings/{id}/complete` | `operation_uuid`, `expected_version`, `occurred_at`; atesta e devolve realização + reserva; somente dono |
| `POST /me/bookings/{id}/review` | `operation_uuid`, `client_uuid`, nota/comentário; exige conclusão |
| `PATCH /me/reviews/{id}` / `DELETE /me/reviews/{id}` | `operation_uuid`, `expected_version`; atualiza nota/texto ou tombstone, devolvendo canônico |
| `GET /experiences/{id}/reviews` | Avaliações públicas paginadas + `rating_average`, `review_count` |
| `GET /providers/{publicUuid}/reviews` | Mesmo contrato agregado por prestador, incluindo só experiências elegíveis |
| `GET /missions` | Catálogo ativo versionado, objetivo/critério/comprovação, sem dados de turistas |
| `GET /me/passport` | Progresso completo, grants, missões e claims do titular, `version`, `updated_at`, `server_time` |
| `POST /me/mission-claims` | `operation_uuid`, missão/versão, identidade pública da oferta, reserva se requerida, relato; servidor deriva validador |
| `GET /me/mission-claims` | Turista lista próprias; prestador somente claims cujo responsável é ele |
| `POST /me/mission-claims/{id}/approve` ou `/reject` | `operation_uuid`, `expected_version`, motivo; aprovação válida gera grant uma vez |
| `GET /me/tourism-changes?cursor=&per_page=` | Feed privado por conta com reservas, vouchers, realizações, próprias avaliações/tombstones, claims, grants e resumo; cursor opaco estável, `next_cursor`, `has_more`, `server_time` |

Projeção pública de oferta pode acrescentar `booking_supported`, `provider_public_id` e agregados de avaliação, preservando campos anteriores. `GET /experiences/{id}/reviews` também é fonte pública de agregados de oferta. Novo cursor de alterações usa sequência monotônica de mudanças por conta, independente de cursores legados por offset. Registrar mudanças destinadas a titular e dono na mesma transação de negócio; evento/grant posterior acrescenta sua própria mudança. Dados de outra conta nunca entram nesse feed. Atualizar cursor local só após persistir toda a página; replay da página é seguro.

Criações: 201 na primeira aceitação, 200 em replay; demais comandos: 200 com resultado canônico. Erros: 401 sem sessão; 403 papel não permitido; 404 recurso inexistente ou alheio; 422 campos/categoria inválidos; 409 com `code` e `current` autorizado para `capacity_unavailable`, `version_conflict`, `invalid_transition`, `hold_expired`, `voucher_already_used`, `duplicate_participation`, `idempotency_mismatch`; 503 recuperável para indisponibilidade temporária de transação. Nunca incluir canônico de conta alheia.

Toda mutação exige UUID de operação estável. Autorizar a conta atual antes de ler recibo; mesma chave/mesmo hash devolve resultado original, com estado atual disponível para pull; mesma chave/payload diferente retorna 409. Reservar a chave do recibo na mesma transação do efeito, antes de executá-lo: tentativas concorrentes da mesma chave convergem para um único commit. Recibos persistem enquanto existir o recurso/histórico, evitando duplicação após longo período offline. Usar restrições únicas também no negócio, pois nova chave de operação não autoriza segunda avaliação/grant. Confirmar+emitir e consumir+iniciar são commits únicos. Dados repetidos com nova chave só são aceitos se a transição ainda for válida.

Alternativa de endpoint monolítico de comandos rejeitada para manter autorização por domínio; o feed de leitura incremental é comum apenas para recuperar alterações privadas.

### 6. Matriz de permissões e privacidade

| Ação | Turista titular | Prestador dono da oferta/contexto | Outro prestador / outro turista | Visitante |
| --- | --- | --- | --- | --- |
| Ler oferta, sessões públicas, avaliações e catálogo de missões | Sim | Sim | Sim | Sim |
| Gerir sessões | Não | Sim, categoria compatível | Não | Não |
| Solicitar reserva | Sim, na própria conta | Não como prestador | Só turista na própria conta | Não |
| Ler reserva/voucher privado | Próprios | Próprios atendimentos | Não | Não |
| Confirmar/recusar | Não | Sim, `requested` válida | Não | Não |
| Cancelar | Própria, pelas regras | Própria confirmada antes do início | Não | Não |
| Inspecionar/consumir voucher/concluir | Não | Sim, vínculo e janela/estado válidos | Não, mesmo sendo guia | Não |
| Criar/editar/excluir avaliação | Autor elegível | Não | Só sobre a própria participação | Não |
| Ver Passaporte/claims privados | Próprios | Só claims sob sua validação | Não | Não |
| Solicitar missão | Própria | Não em nome do turista | Só turista na própria conta | Não |
| Aprovar/rejeitar missão manual | Não | Só tipo de missão e contexto autorizados | Não | Não |
| Conceder missão automática/alterar progresso | Não | Não | Não | Não; somente processador do servidor |

Guia só valida claims de suas vivências; barqueiro de seus passeios; cozinheira de sua refeição/atividade; artesã de sua oferta e missão de saberes. Um papel não concede acesso global à comunidade. Proibir autoatestado e identificação arbitrária de turista por e-mail/documento: o responsável seleciona claims recebidos, ligados ao titular e contexto autorizado.

Avaliações públicas mostram primeiro nome derivado da conta, sem e-mail, telefone, user_id privado, datas de reserva, QR, acompanhantes ou detalhes de missão. Prestador vê apenas nome do titular, quantidade e dados necessários ao atendimento. Nenhum feed público expõe claims/grants individuais. Não interpretar homologação automática como Cadastur.

### 7. Avaliações reais e agregação

Somente `completed` com evento único autoriza avaliação pelo turista titular, uma por booking, incluindo grupos. Nota inteira 1 a 5 e comentário de 1 a 2000 caracteres, texto simples com renderização escapada. Recusada, cancelada, expirada, `no_show`, voucher apenas emitido/usado ou conclusão apenas local não elegem. Avaliação referencia oferta e prestador derivados da reserva; nunca alvo escolhido livremente.

Autor pode editar nota/texto a qualquer momento após conclusão, com versão e nova data de edição, ou excluir logicamente. Exclusão é terminal nesta versão, impede nova avaliação da mesma participação e sai da listagem/contagem; outra avaliação exige outra participação realizada. Não permitir edição pelo prestador. Moderação por denúncias é evolução posterior, sem criar editor administrativo irrestrito.

Nota agregada = média aritmética das notas de avaliações não excluídas, sem peso por quantidade de participantes; resposta com uma casa decimal e contagem inteira. Por prestador, contar avaliações únicas de todas as suas ofertas agendáveis; por oferta, apenas a respectiva oferta. Criar/editar/excluir recalcula ou consulta o agregado na mesma visão consistente. Sem registros: média `null`, contagem 0 e “Ainda sem avaliações”, nunca nota zero/fictícia. Cache informa data e não inclui rascunhos pendentes nos agregados públicos.

### 8. Catálogo inicial de missões sugeridas

Estas quatro missões são sugestões desta proposta. O artigo estabelece os eixos culturais/ambientais e a progressão, sem prescrever estes nomes, quantidades ou níveis.

| Código / selo | Descrição e objetivo | Critério de conclusão | Comprovação e responsável |
| --- | --- | --- | --- |
| `memorias-do-lugar` / Memórias | Conversar sobre um aspecto da história local apresentado pela comunidade; aproximar visitante de sua memória | Participação concluída em trilha ou passeio e conversa sobre conteúdo compartilhável, com relato breve | Claim vinculado à reserva; guia ou barqueiro dono confirma que acompanhou a conversa; mera conclusão não prova aprendizagem |
| `saberes-compartilhados` / Saberes | Conhecer técnica de artesanato ou preparo tradicional com consentimento do prestador; valorizar conhecimento comunitário | Encontro educativo sobre processo/material de uma oferta de artesã ou cozinheira, sem exigir aquisição | Turista escolhe oferta publicada e envia relato; dono da oferta, do papel permitido, atesta encontro. Refeição pode vincular reserva concluída, artesanato não inventa reserva/compra |
| `cuidado-com-o-territorio` / Cuidado | Participar de orientação e ação ambiental segura organizada pelo responsável; valorizar conservação | Após passeio/trilha concluído, realizar atividade combinada, como orientação de descarte e cuidado com resíduos próprios | Claim da reserva concluída + atestado do guia/barqueiro sobre a atividade. Não usar GPS, foto obrigatória ou conclusão do passeio como prova dessa ação |
| `encontro-com-servicos-locais` / Encontro | Vivenciar um serviço local oferecido no catálogo; reconhecer o trabalho comunitário | Primeira reserva de barco/trilha/refeição com `participation_completed` aceito | Concessão automática pelo evento único do servidor; preço, compra, abertura da tela ou check-in isolado não concluem a missão |

Prova manual: estado `submitted → approved/rejected`; aprovação/rejeição pelo responsável com versão; rejeição tem motivo e não concede. Turista pode submeter novo claim depois de rejeição com nova identidade, mas somente um claim pendente por turista/missão/contexto e um grant por turista/missão. Claims aprovados são finais; repetição de evento/claim não soma progresso. Revalidar contexto/autoridade no servidor na aprovação; contexto legado indisponível não gera aprovação por inferência.

Conteúdo não solicita divulgação de conhecimento reservado nem atividade ambiental arriscada; o relato descreve aprendizado compartilhável, sem mídias obrigatórias. A missão de saberes dá caminho de participação cultural sem compra e sem agendamento de produtos. Prestador aprova evidência humana contextual, não se cria “selo livre” por nome/e-mail.

Progressão proposta v1: 0 missões = “Início”; 1-2 = “Aprendiz”; 3-4 = “Parceiro”. Persistir quantidade e nível reconstruíveis dos grants; quatro selos no máximo nesta versão, sem pontos por gasto, ranking ou prêmio. Nível mais alto exige diversidade porque há apenas uma missão automática de serviço. Missões inativadas não aceitam novos claims; conquistas antigas permanecem com sua versão e seguem no histórico/progressão v1. Atualizar texto não apaga selo. Validação participativa do vocabulário/conteúdo antecede ativação em campo; critérios funcionais acima já estão definidos para implementação.

“Liberar Selo” do guia abre claims aguardando confirmação de suas reservas/contextos, apresenta objetivo e evidência e envia aprovação online ou deixa **atestado pendente de envio** offline. Aprovação offline não mostra selo concedido. Não permitir escolher qualquer turista para lançar selo. Outros painéis incluem lista equivalente restrita às missões pertinentes.

### 9. Persistência local, comandos e sincronização

Evoluir Hive schema 4 → 5 aditivamente com caixas privadas de sessões/reservas/vouchers/realizações/reviews/claims/grants/passaporte e caixa pública separada para missões/avaliações. Chaves privadas incluem conta + recurso; listas de prestador também são partições da conta, sem misturar dados com o cache público. Código de voucher fica apenas em caixa privada da sessão autenticada, sem compartilhamento pelo feed. Após logout não é consultável por navegação pública.

Manter `sync_outbox` para catálogo/mídia intacta. Adicionar `tourism_outbox` com envelope próprio (`schema_version`, operação, ator, tipo/ID, ação, payload, versão esperada, dependências, tentativa/erro/próxima tentativa); integrar ambos ao mesmo coordenador e ciclo de sessão. Isso reutiliza coordenação/backoff sem inserir ações novas no parser que assume barco. Tipos/versões desconhecidos ficam preservados como não suportados, nunca executados como outra ação.

Ampliar o padrão de intenção durável de `sync_meta` com `tourism_intent:`: gravar intenção, aplicar registro+comando, flush, retirar intenção; recuperação idempotente após reinício. Não chamar isso de transação multicaixa Hive. Para cada resposta: persistir canônico/recibo e só então retirar comando; se cair entre as etapas, replay remoto responde sem efeito duplicado. Projeção canônica e intenção local permanecem separadas; pull novo não apaga trabalho local pendente.

| Operação | Sem rede | Efeito autoritativo |
| --- | --- | --- |
| Ler voucher/passaporte/reservas já recebidos | Disponível com última sync e aviso de desatualização | Nenhum |
| Solicitar reserva | Gravar intenção com sessão/quantidade; `pending_sync` sem código de voucher ou vaga garantida | Servidor revalida sessão, horário e capacidade ao receber; pode rejeitar |
| Cancelar reserva | Gravar pedido pendente e manter estado remoto anterior visível | Liberação/revogação só após aceite; prazo usa recebimento no servidor |
| Criar/editar/excluir review elegível | Rascunho/alteração pendente, separada da projeção pública | Servidor revalida realização, autoria, versão e duplicidade |
| Submeter claim/atestar missão/concluir participação já iniciada | Pendência privada; não concede selo/nova elegibilidade | Validação e evento só no commit do servidor |
| Abrir/alterar sessão, confirmar/recusar reserva | Exige conexão nesta versão | Evita aplicar disponibilidade e decisão vencidas sem revisão |
| Inspecionar/consumir voucher | Bloqueado; pode conservar UUID de tentativa cujo resultado se perdeu | Exige comunicação e commit online |

Sincronizar comandos em ordem por conta/recurso/dependência (ex.: solicitar antes de cancelar). Não compactar comandos de transição como updates de catálogo. Intenção ainda não enviada pode ser descartada só se comprovadamente nunca tentada; após timeout, tratar resultado como desconhecido e reconciliar por UUID. Nova tentativa não recebe UUID novo automaticamente.

401 suspende envio privado até autenticação; 403/404/422 e conflito de negócio são terminais/revisáveis, sem loop de retry. Conservar payload e resposta autorizada para correção; revisão gera novo comando quando apropriado. Timeout/5xx/503 usam backoff e UUID original. Conflito de versão apresenta canônico e ação de revisar/desistir; não confirmar nem sobrescrever automaticamente. O servidor usa seu relógio para todos os prazos.

Integrar no bootstrap/retomada/hint de conectividade/nova tentativa manual existentes, sem prometer background contínuo. Capturar conta e geração antes de cada envio/persistência; logout/troca de conta abortam publicação de respostas antigas e impedem envio sob token novo. Operação já efetivada sob conta antiga será recuperada quando essa conta voltar. Cursores novos são por conta e domínio; feed incremental e Passaporte completo reparam lacunas. Tombstones de avaliações e estados finais impedem que pull ressuscite conteúdo excluído. Cache público preserva apenas dados públicos.

Alternativas rejeitadas: migrar toda fila de catálogo para envelope genérico nesta entrega (risco de pendências); tratar `pending_sync` como `requested/confirmed` (promessa incorreta); apagar fila ao sair (perda de trabalho).

### 10. Interface e rastreabilidade da aceitação

Integrar o callback do detalhe a seleção de sessão, quantidade por categoria e resumo; ao solicitar, distinguir “Pendente de envio”, “Aguardando confirmação do prestador” e “Confirmada”. Visitante pode consultar catálogo salvo, mas para solicitar precisa do fluxo de autenticação vigente. Artesanato recebe explicação sem formulário de vagas. Sem sessão/rede, comunicar o limite e permitir pendência apenas para sessão já conhecida, sem inventar agenda.

Meus Vouchers lista documentos por estado e reservas ainda sem voucher em seção identificada; documento offline inclui código/QR salvo e situação conhecida, sem indicador de validade online. Perfil conta vouchers `issued` conhecidos, rotulados “Vouchers ativos na última sincronização”, e selos concedidos únicos; sem primeira sync usar indisponível, após sync vazia usar 0. Manter “Experiências disponíveis” como catálogo, não alterar para realizadas. Passaporte mostra objetivo, progresso, evidência e pendências por missão. Painéis usam reservas reais por sessão em área distinta dos contadores legados. Navegação em abas, volta do detalhe, busca/localidade/categoria/rolagem e acessibilidade são preservadas.

| Critério | Requisito | Evidência futura mínima |
| --- | --- | --- |
| AC03-1 | RF03 | Botão abre oferta correta, categorias/unidades e sessões reais; dois titulares disputam última vaga com um único vencedor |
| AC03-2 | RF03 | Solicitar → confirmar → voucher 1:1; replay, retenção vencida, recusa e cancelamento não duplicam nem vazam capacidade |
| AC03-3 | RF03 | Só dono consome QR uma vez; offline bloqueia; cancelamento/consumo concorrentes têm vencedor único |
| AC03-4 | RF03 | Check-in inicia; conclusão atestada cria evento único; relógio ou QR exibido não criam realização |
| AC05-1 | RF05 | Titular de concluída cria uma avaliação; outra conta, duplicidade e estados inelegíveis falham |
| AC05-2 | RF05 | Edição/exclusão versionadas atualizam agregados/listas; autor público mínimo e vazio honesto |
| AC09-1 | RF09 | Quatro missões com eixos e provas definidos, sem exigir aquisição; só evento confiável automatiza |
| AC09-2 | RF09 | Guia valida apenas próprios claims; evento/atestado repetido gera um selo; progresso sobrevive reinício/troca de instalação |
| AC09-3 | RF09 | Passaporte/perfil usam grants reais e distinguem pendência; GPS fixo nunca satisfaz missão |
| ACOFF-1 | RF06/RF08/RNF03 | Vouchers/progresso recebidos consultáveis offline; pedido local não é confirmado; journal e retry recuperam após reinício |
| ACOFF-2 | RF08/RNF03 | Logout/troca de conta durante resposta não vazam dados nem enviam fila de outra conta; feed/pull não apagam pendências |

## Risks / Trade-offs

- [Retenções impedem outros visitantes de solicitar] → TTL de 24h limitado ao início, uma participação ativa por titular/sessão, liberação lazy e rotina; medir uso antes de adicionar políticas de abuso mais amplas.
- [Sem rede no local da experiência] → documento salvo consultável, mas check-in online obrigatório; registrar explicitamente a limitação no ensaio comunitário. Validação offline segura exigiria mudança futura de protocolo.
- [Conferir QR não prova aprendizado nem término] → conclusão separada pelo dono e missões manuais com contexto; o sistema audita atestados, não promete eliminar fraude humana.
- [Contadores antigos sugerem disponibilidade divergente] → rótulos de catálogo/manual separados; agenda nova usa apenas reservas por sessão, sem backfill presumido.
- [Nova sessão poderia competir com a agenda de outra oferta] → impedir sobreposição do mesmo guia/barqueiro; refeição limita porções por oferta, com limite operacional explicado.
- [Dados locais/QR em aparelho compartilhado] → isolamento por conta, bloqueio de navegação após logout, código fora de feed/log; não alegar cifragem Hive inexistente como garantia entregue.
- [Agregados ou progresso atrasam após falha] → eventos/alterações duráveis, processamento idempotente e reconstrução; UI distingue sync antiga de zero real.
- [SQLite mascara concorrência] → processos reais, arquivo compartilhado e teste no banco configurado para implantação; não aprovar apenas com testes sequenciais.
- [Missões sugeridas podem não representar a comunidade] → revisão participativa de linguagem/atividade antes de ativar em campo; preservar consentimento e não exigir saber reservado ou compra.

## Migration Plan

1. Registrar inventário/backup de banco e Hive de teste populados, inclusive pendências de mídia/catálogo e localidades; não executar `migrate:fresh` nem reset de caixas. Usar as mudanças atuais como base, sem supor que todas suas tarefas estão encerradas.
2. Publicar primeiro API aditiva com novos relacionamentos/índices, UUID público de prestador, seeds idempotentes de missões e feed privado. Catálogo anterior continua operando; não criar reservas, reviews ou grants fictícios para dados existentes.
3. Validar migrações repetíveis/interrompidas em cópia populada. Ofertas sem sessões permanecem sem agendamento até o dono cadastrar agenda. Testar clientes/payloads legados e capas/localidades após evolução.
4. Entregar Hive 5 com novas caixas/journal e dispatcher dedicado acoplado ao coordenador. Não reescrever IDs privados/públicos nem apagar outbox anterior. Adicionar páginas depois dos contratos e recuperação testados.
5. Ativar agenda → reserva → confirmação/voucher → check-in → realização → avaliações/missões, nessa ordem. Ativar missões com conteúdo revisado, sem bloquear os contratos básicos na espera de polimento editorial.
6. Ensaiar API real entre contas/armazenamentos distintos, interromper conexão antes e depois do commit, reiniciar app e reconciliar. Registrar IDs não secretos, contagens, estados e resultados; nunca capturar códigos/token em evidência pública.
7. Reversão operacional desativa novas entradas/rotas de escrita conservando leitura/histórico e atendimento das reservas já confirmadas. Não remover tabelas/colunas/caixas com dados, reverter grants ou baixar versão Hive. Corrigir por migração posterior; se app antigo não entende Hive 5, apresentar atualização necessária em vez de destruir base.

## Open Questions

- Qual vocabulário, texto de história e exemplos ambientais cada comunidade deseja compartilhar? Revisão editorial dentro dos quatro critérios/provas definidos, sem atribuir esses textos ao artigo.
- Qual pacote de geração e leitura de QR atende as versões/plataformas reais e quais aparelhos serão usados no ensaio? Selecionar na implementação mediante regras de dependências do projeto; contrato opaco e entrada manual permanecem obrigatórios.
- Qual ambiente e banco configurado receberão o ensaio de implantação? SQLite é a base de desenvolvimento observada; testar também o banco alvo selecionado antes de ativar o fluxo.

Prazos, categorias, elegibilidade, consumo online e níveis já estão definidos como propostas para revisão; não são decisões deixadas implicitamente para o código.
