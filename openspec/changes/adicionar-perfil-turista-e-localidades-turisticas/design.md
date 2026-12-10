# Design

## Context

Ver `proposal.md` para motivação e escopo. A inspeção do projeto identificou:

- `RoleLandingPage` abre `TouristExplorePage` para turista. A navegação inferior já tem Perfil, mas o handler apenas chama `showFeatureUnavailable`; o cabeçalho usa “RDS Rio Negro, AM” fixo.
- `OfferPresentation` e `OfferPresentationFields` concentram `community` nos quatro formulários. O valor é texto livre; origem/destino de barco são campos próprios. O botão de GPS da trilha usa coordenadas simuladas, e a projeção pública não as divulga.
- `PublicExperience` e os recursos da API já transportam `community`. A API aceita categoria/busca e paginação, mas não localidade; o cache público é compartilhado e contém somente dados públicos.
- `AuthenticatedProfile` já oferece nome e identidade. O protótipo `ProfileScreen.tsx` reproduz a referência enviada, mas seus números e selo Cadastur são demonstrativos. O banco atual não possui vouchers, selos ou histórico de participação; `TouristProfile` guarda preferências de viagem.
- `AuthSession.clearToken()` existe, mas não há fluxo de logout, endpoint de revogação ou método para remover apenas o ponteiro de perfil ativo. `SyncCoordinator` controla gerações de sessão, porém precisa invalidá-las na saída; `restoreCachedProfile()` atualmente restaura a identidade sem verificar um encerramento explícito. O controller mantém perfil, repositórios e listas privadas em memória.
- O Hive está no schema 3. Existem modificações locais da mudança de enriquecimento de ofertas; elas constituem a base observada e não serão sobrescritas. `openspec/specs` não possui specs principais; a conciliação dos deltas abertos foi registrada na proposta.

## Goals / Non-Goals

**Goals:** uma chave geográfica compartilhada entre cadastro, API, cache e descoberta; dados de referência reproduzíveis; migração sem perda de autoria; encerramento de sessão resistente a respostas atrasadas; navegação turística com estado preservado.

**Non-Goals:** transformar o cadastro em sistema geográfico completo, determinar distância ou posição física, importar comunidades de toda a Amazônia ou inferir autorização de visitação. A base é fixa para os usuários e mantida por versões do produto; não será criada uma interface administrativa nesta mudança. Indicadores futuros do perfil não ganham tabelas ou APIs fictícias.

## Decisions

### 1. Base canônica em banco com uma carga inicial rastreável

Criar tabela `localities` com `id` string imutável (até 120 caracteres), `name`, `kind` (`municipality`/`community`), `state` (`AM`), `parent_id` anulável, `active`, `catalog_version`, `sources` (URLs/documento/página) e `researched_on`. Comunidades apontam para um município; municípios não têm pai. A API projeta `municipality_id`, `municipality_name` e `display_name`, por exemplo “Tumbira — Iranduba, AM”. O ID não é código IBGE nem é regenerado quando um nome muda.

Usar o mesmo ID fixo em todos os ambientes, com índice e FK de `parent_id`; rejeitar ciclos, pai de tipo incompatível, UF diversa e referência inexistente. Exclusão física de localidade referenciada fica impedida; mudanças de disponibilidade usam `active`. Alias para grafias anteriores só existe quando houver evidência e contexto, nunca apenas distância textual.

Manter um manifesto versionado em `api/database/data/tourist_localities.v1.json`, consumido por seeder idempotente e copiado para `assets/data/tourist_localities.v1.json` no app. Um teste compara versão, IDs, nomes, hierarquia e checksum das duas cópias. O manifesto é fonte da carga, enquanto a consulta em execução usa a tabela e o cache. Não consultar sites de turismo em execução, nem extrair localidades dos textos das ofertas.

Alternativas: listas independentes nas telas divergem; `distinct community` incorpora erros e omite localidades sem oferta; geocodificação exige uma precisão inexistente. O catálogo controlado atende à decisão explícita do usuário sem dependências novas.

### 2. Inventário pesquisado para a versão inicial

Pesquisa realizada em **09/12/2026**. A seleção abaixo define **39 registros: 28 municípios e 11 comunidades**. Os municípios são o recorte de janeiro/2026 mostrado no Mapa 01 do Plano Estadual, não uma afirmação de que a composição atual do Mapa do Turismo permaneça idêntica. O plano também descreve regiões mais amplas: não confundir essa regionalização com os 28 municípios do mapa. A seleção pode ser ampliada por nova versão revisada, sem permitir digitação livre no app.

Municípios (`kind: municipality`, `parent_id: null`, `state: AM`), todos com fonte [1]:

| ID estável | Nome |
| --- | --- |
| `am-manaus` | Manaus |
| `am-rio-preto-da-eva` | Rio Preto da Eva |
| `am-presidente-figueiredo` | Presidente Figueiredo |
| `am-iranduba` | Iranduba |
| `am-novo-airao` | Novo Airão |
| `am-caapiranga` | Caapiranga |
| `am-manacapuru` | Manacapuru |
| `am-itacoatiara` | Itacoatiara |
| `am-sao-sebastiao-do-uatuma` | São Sebastião do Uatumã |
| `am-barcelos` | Barcelos |
| `am-santa-isabel-do-rio-negro` | Santa Isabel do Rio Negro |
| `am-sao-gabriel-da-cachoeira` | São Gabriel da Cachoeira |
| `am-nhamunda` | Nhamundá |
| `am-parintins` | Parintins |
| `am-barreirinha` | Barreirinha |
| `am-boa-vista-do-ramos` | Boa Vista do Ramos |
| `am-maues` | Maués |
| `am-borba` | Borba |
| `am-humaita` | Humaitá |
| `am-novo-aripuana` | Novo Aripuanã |
| `am-careiro` | Careiro |
| `am-manaquiri` | Manaquiri |
| `am-coari` | Coari |
| `am-tefe` | Tefé |
| `am-uarini` | Uarini |
| `am-tabatinga` | Tabatinga |
| `am-benjamin-constant` | Benjamin Constant |
| `am-atalaia-do-norte` | Atalaia do Norte |

Comunidades (`kind: community`, `state: AM`); o município define `parent_id` pelo ID da tabela anterior:

| ID estável | Nome canônico | Município | Referência territorial | Fontes |
| --- | --- | --- | --- | --- |
| `am-iranduba-tumbira` | Tumbira | Iranduba | RDS Rio Negro | [2] |
| `am-iranduba-sahu-ape` | Sahu-Apé | Iranduba | Comunidade indígena | [3] |
| `am-manaus-bela-vista-do-jaraqui` | Bela Vista do Jaraqui | Manaus | RDS Puranga Conquista | [4] |
| `am-manaus-nova-esperanca-rio-cuieiras` | Nova Esperança (Rio Cuieiras) | Manaus | RDS Puranga Conquista | [5], [6] |
| `am-manaus-sao-joao-do-tupe` | São João do Tupé | Manaus | RDS do Tupé | [7], [8] |
| `am-manaus-livramento-tupe` | Livramento (Tupé) | Manaus | RDS do Tupé | [7], [8] |
| `am-manaus-juliao-tupe` | Julião (Tupé) | Manaus | RDS do Tupé | [7], [8] |
| `am-manaus-agrovila-tupe` | Agrovila (Tupé) | Manaus | RDS do Tupé | [7], [8] |
| `am-manaus-colonia-central-tupe` | Colônia Central (Tupé) | Manaus | RDS do Tupé | [7] |
| `am-manaus-tatulandia-tupe` | Tatulândia (Tupé) | Manaus | RDS do Tupé | [7], [8] |
| `am-rio-preto-da-eva-aldeia-beija-flor` | Aldeia Beija-flor | Rio Preto da Eva | Comunidade indígena | [9] |

Fontes consultadas, com conteúdo suficiente para nome, contexto territorial ou atividade turística:

1. [Amazonastur — Plano Estadual de Turismo 2026–2036, Mapa 01, p. impressa 25 / página 27 do PDF](https://www.amazonastur.am.gov.br/wp-content/uploads/2026/04/PLANO_ESTADUAL_DE_TURISMO_2026_2036.pdf#page=27). Fundamenta o recorte dos 28 municípios.
2. [TRT da 11ª Região — Comunidade Tumbira e seu modelo de vida sustentável](https://portal.trt11.jus.br/index.php/comunicacao/10849-comunidade-tumbira-apresenta-a-justica-do-trabalho-modelo-de-vida-sustentavel-na-amazonia). Identifica Iranduba, RDS Rio Negro, ecoturismo e artesanato.
3. [Amazonastur — Ordenamento Turístico na Comunidade Sahu-Apé, em Iranduba](https://www.amazonastur.am.gov.br/amazonastur-avanca-com-plano-de-ordenamento-turistico-na-comunidade-sahu-ape-em-iranduba/).
4. [Amazonastur — Qualificação turística em Bela Vista do Jaraqui](https://www.amazonastur.am.gov.br/comunidade-bela-vista-do-jaraqui-recebe-qualificacao-turistica-em-acao-da-amazonastur-com-sema-e-sebrae/). Situa a comunidade na zona rural de Manaus e na RDS Puranga Conquista.
5. [Jornal da USP — Turismo comunitário em Nova Esperança](https://jornal.usp.br/ciencias/comunidade-indigena-do-amazonas-obtem-sucesso-com-praticas-de-turismo-comunitario/). Identifica Rio Cuieiras e o contexto turístico.
6. [Artigo acadêmico — Turismo em territórios indígenas: Nova Esperança, Rio Cuieiras](https://www.scielo.br/scielo.php?pid=S1982-61252022000100412&script=sci_arttext). Situa a comunidade na área rural de Manaus.
7. [Prefeitura de Manaus — Capacitação turística nas seis comunidades do Tupé](https://www.manaus.am.gov.br/noticia/gestao/moradores-tupe-curso-turismo/). A listagem foi obtida pela indexação da página; a abertura direta retornou indisponibilidade na pesquisa. Não confundir “Agrovila” com a grafia “Agrovida” de outras fontes.
8. [Mosaico do Baixo Rio Negro — RDS do Tupé](https://mosaicodobaixorionegro.eco.br/rds-do-tupe/). Confirma Manaus e a relação das seis comunidades; usa “Central” onde a Prefeitura usa “Colônia Central”. Essa equivalência é específica da RDS do Tupé e não um alias global.
9. [Amazonastur — Oficina turística na Aldeia Beija-flor](https://www.amazonastur.am.gov.br/amazonastur-realiza-oficina-de-elaboracao-e-precificacao-de-roteiros-turisticos-na-comunidade-aldeia-beija-flor/). Identifica Rio Preto da Eva.

As fontes comprovam a referência territorial/turística, não disponibilidade comercial atual, representação de toda a comunidade ou permissão de visita. Não cadastrar pousadas como se fossem comunidades nem usar Tefé como município de qualquer comunidade da RDS Mamirauá sem comprovação individual. Municípios e comunidades da tabela são selecionáveis mesmo sem ofertas; não gerar ofertas ou coordenadas para preencher o catálogo.

### 3. Contratos públicos e privados aditivos

| Operação | Contrato proposto |
| --- | --- |
| `GET /api/localities` | Público; devolve snapshot completo `{version, researched_on, data}` com ativos e inativos, IDs, hierarquia, nomes e fontes. Sem paginação nesta base pequena. `query` e `municipality_id` opcionais servem a consultas, mas a sincronização sempre baixa o snapshot sem filtros. |
| `POST/PATCH /api/me/catalog/{type}` | Contrato novo com `location_version: 1` e `locality_id` ativo. FK anulável para legado. Texto `community` é gerado pelo servidor a partir da localidade; valor fornecido pelo cliente não define a identidade. |
| `GET /api/me/catalog/{type}` | Acrescenta ID, discriminador e rótulo canônico no envelope de dados existente, sem expor dados de outros proprietários. |
| `GET /api/experiences` | Acrescenta filtro opcional `locality_id`. Aplica comunidade exata ou município + filhos antes de categoria/busca/paginação; ID inexistente retorna 422. Acrescenta projeção geográfica descrita abaixo. |
| `POST /api/logout` | Autenticado; revoga somente o token corrente e responde 204; token ausente/inválido responde 401. Não há revogação de todas as sessões. |

Na projeção pública, acrescentar `locality_id`, `locality_name`, `municipality_id`, `municipality_name` e `locality_catalog_version`, mantendo `community` como apresentação compatível. Elevar `projection_schema_version` para 2, tolerando projeções anteriores. A projeção permite filtrar offline mesmo se uma atualização do catálogo de referência ainda não foi baixada. `updated_at` público considera também a alteração da localidade relacionada, sem revelar informações privadas. Relações são carregadas em conjunto para evitar consultas repetidas por card.

Se houver qualquer campo do contrato geográfico novo, exigir discriminador suportado e ID válido; a omissão completa mantém o caminho legado. `presentation_version: 1` continua independente: a validação existente de `community` deve ser adaptada para aceitar o texto derivado quando `location_version` estiver presente. Payload legado em uma oferta já vinculada conserva ID, discriminador e texto canônico, mesmo que traga outro texto livre. Novas ofertas antigas podem continuar sem ID; não exigir uma migração artificial de filas pendentes.

O novo seletor substitui somente o campo comum “Comunidade/localidade”. Origem/destino do barco continuam operacionais; a localidade é o embarque principal. Para as outras categorias, representa prestação/retirada. Uma oferta possui uma localidade nesta mudança. Não há inferência por GPS, endereço, rota ou nome do dono.

### 4. Cache de referência e migração local

Elevar o Hive para schema 4 com um box `localities`, contendo um snapshot completo em uma única chave (dados + versão). Carregar o manifesto embarcado apenas na ausência de snapshot válido; jamais substituir uma versão remota mais nova por uma embarcada antiga. Validar versão monotônica, IDs únicos, tipo, UF e hierarquia antes da troca inteira. Acrescentar repositório de localidades em `OfflineSyncRepositories` e inicializá-lo no bootstrap antes dos formulários. As consultas de referência são públicas e independentes de token, também após logout.

Campos geográficos opcionais entram nos modelos de apresentação da oferta e do catálogo público, serialização e transporte. Mapas Hive antigos permanecem legíveis; preservar IDs públicos/privados, capas, autoria, revisão e filas. Não percorrer a fila para acrescentar `location_version` a payloads legados.

Atualizações de referência não apagam registros históricos nem vínculos de ofertas. Itens inativos ficam fora das novas opções de select. Ao editar oferta ligada a um inativo, mostrar o rótulo anterior e exigir alternativa ativa; uma operação offline rejeitada por desativação remota conserva formulário/dados e fornece correção, sem escolher outra localidade automaticamente.

Persistir a preferência turística em `sync_meta`, com chave por conta (`tourist:<userId>:selected_locality_id`) e chave separada para consulta pública sem sessão. Ausência de preferência usa “Todas as localidades”, uma opção de UI e não um registro da tabela. Ao desativar uma seleção, informar a mudança e voltar a Todas. Logout retira a preferência da memória de navegação, mas não a transfere para outra conta nem apaga a preferência salva do dono.

### 5. Select comum e descoberta filtrada

Criar um componente de seleção pesquisável que usa o repositório e guarda o ID selecionado. Busca normaliza acentos, caixa e espaços somente para encontrar opções; não cria vínculos por comparação aproximada. Exibir município/AM e tipo para distinguir cidade de comunidade. Sem resultado, mostrar “Localidade não encontrada na base”; sem base válida, apresentar falha e nova tentativa, nunca trocar para texto livre. Os quatro formulários reutilizam esse componente em `OfferPresentationFields`.

A seleção do turista é uma lista/modal pesquisável da mesma base fixa, acessível pelo cabeçalho. Selecionar município filtra pelo ID dele ou `municipality_id`; comunidade usa igualdade de `locality_id`. Categoria e busca continuam combináveis. Localidades sem ofertas permanecem selecionáveis. Registros legados sem vínculo aparecem em Todas com “Localidade não vinculada”, mas não em um filtro específico só por coincidência do texto.

Propagar `locality_id` em `CatalogRemoteClient`, `RemoteCatalogApi`, `SyncCoordinator.refreshPublic` e `SyncPuller`. Chaves de cursor incluem localidade, categoria e busca em serialização estável; preservar o caminho sem filtros para compatibilidade e não reutilizar cursores antigos em consultas novas. Mudança de filtro começa na primeira página; Carregar mais usa somente o cursor daquele filtro. Deduplicar por identidade pública e conservar cache baixado de outras localidades.

Proteger a lista ativa com geração da consulta: resposta de localidade anterior pode enriquecer dados públicos, mas não substituir cursor, estado vazio, contagem ou seleção atuais. Online, requisitar diretamente o filtro selecionado para evitar falsos vazios causados pela primeira página geral. Offline, filtrar o cache salvo e explicitar sua cobertura parcial. O contador do perfil usa todos os registros salvos no filtro geográfico, sem aplicar busca/categoria, e inclui aviso “No catálogo salvo”; não criar um total remoto fictício a partir de uma página.

### 6. Navegação e perfil do turista

Introduzir um contêiner turístico em `presentation/home/views` que controla as abas Explorar/Perfil, a preferência e a navegação inferior. Reutilizar `TouristExplorePage` como conteúdo com opção de navegação externa; manter seu estado montado ao trocar abas. O acesso público `readOnly` continua sem perfil privado. Detalhes continuam sendo rotas sobre o contexto do catálogo, com retorno preservado.

Criar a página de perfil em `presentation/home/views`, com componentes do tema existente: título Perfil, cartão branco arredondado, avatar verde com ondas, nome autenticado, três indicadores, bloco de dois atalhos e botão contornado “Sair da Conta”. Leitura de identidade ocorre pelo repositório ativo, com perfil recebido na autenticação como fallback vinculado à mesma conta, inclusive quando não há `OfflineSyncScope` em testes. Não copiar `verified` do prestador para Cadastur do turista; omitir essa insígnia até haver dado próprio.

Vouchers/Selos usam valor ausente e “Em breve”. Experiências usa estado de carregamento/falha/valor real do cache e rótulo “Experiências disponíveis”, com disposição adaptável para o texto maior. Atalhos de passaporte/voucher mantêm `showFeatureUnavailable`, inclusive pelas abas existentes. Refresh do catálogo ou troca geográfica atualiza o resumo. Rolagem, `SafeArea`, foco/semântica e nome longo fazem parte da revisão visual.

Alternativa de empilhar nova página a cada toque em Perfil criaria duplicatas e perderia estado. Um contêiner mantém as duas áreas e a aba ativa em um único lugar; o teste de destino em `role_landing_page_test.dart` deve ser atualizado para essa composição.

### 7. Logout compartilhado com limite de sessão explícito

Centralizar a operação junto de `session_transition.dart`/serviço de sessão, injetável em testes. Um componente de botão reutilizável entra após o conteúdo principal dos quatro painéis e após os atalhos turísticos. Bloquear duplo toque. Não exigir confirmação adicional para a ação já nomeada “Sair da Conta”.

Fluxo proposto:

1. Serializar transições de login/cadastro/logout. Capturar em memória o token da sessão atual; suspender novos envios privados e incrementar a geração imediatamente.
2. Persistir um marcador de saída iniciada em `sync_meta`, limpar a credencial utilizável e confirmar sua remoção. Token em memória para revogação não entra em fila ou log.
3. Desativar apenas o ponteiro `active_profile_id`; zerar perfil, referências a repositórios privados e listas no controller, notificando a UI. Acrescentar `clearActive` ao repositório de perfil e `deactivateProfile` ao controller, com proteção a resultados de reload iniciados antes da saída. Não apagar boxes de ofertas, imagens ou outbox.
4. Limpar toda a pilha autenticada com `pushAndRemoveUntil` para `LoginView`. Revogação HTTP limitada por timeout pode terminar independentemente da navegação, sempre com o token capturado. 401 é encerramento remoto já efetivo; falha de rede não restaura a sessão. Não persistir uma credencial encerrada para tentar revogar futuramente.

Guardar gerações nas requisições e conferir antes de salvar perfil, aplicar dados privados, fazer callback/reload ou despachar a próxima operação; ampliar os pontos atuais em puller/dispatcher para abranger logout. Uma requisição já recebida pelo servidor pode terminar sob seu dono original, mas não pode reativar perfil ou mudar a conta atual. Não esperar sincronização de toda a fila para permitir sair.

No bootstrap, marcador de saída iniciada impede restauração privada e completa a limpeza pendente antes de habilitar autenticação. Sem token e sem sessão ativa não executar sync privado; eventos de retomada ficam limitados à consulta pública. Em nova autenticação, instalar token e perfil sob a mesma exclusão mútua e só então remover o marcador. Se uma etapa de armazenamento falhar, manter operações privadas bloqueadas, comunicar a falha e permitir nova tentativa; não declarar logout concluído até remover a credencial utilizável. Não tratar como saída uma simples falha de rede no refresh.

Alternativas: só navegar deixa token/controller ativos; apagar Hive inteiro perde trabalho; revogar todas as sessões afeta outros aparelhos. O fluxo delimita a conta sem destruir dados e mantém saída offline.

### 8. Migração do texto livre e precedência das specs

Adicionar `locality_id` e `location_version` anuláveis nas quatro tabelas de ofertas em nova migração; não editar migrações anteriores. A coluna `community` fica preservada. Fazer backfill separado e idempotente, com relatório de vinculados/pendentes. Vincular automaticamente somente rótulos canônicos qualificados por município ou mapeamentos explicitamente revisados; nomes comunitários soltos, como “Nova Esperança” ou “Central”, não são evidência suficiente em uma base inicial parcial. Não atribuir Manaus ou RDS Rio Negro como padrão.

No app, o formulário de edição mostra o texto anterior como referência somente leitura e o select vazio se faltar vínculo. A confirmação nova exige seleção, mantendo identidade e versão da oferta. Leituras antigas continuam funcionando. Links resolvidos por backfill devem atualizar timestamps/versão conforme o protocolo de concorrência, evitando alterar silenciosamente um registro que um cliente está editando.

Esta mudança evolui a regra “Dados públicos próprios da oferta” de `provider/offer-presentation`: o valor passa a vir do select canônico para clientes novos. Como esse delta ainda não está em uma spec principal, não criar `MODIFIED` para uma capacidade inexistente. Na futura consolidação, ajustar a redação principal para o select e manter os cenários de compatibilidade. Esta regra e as novas specs prevalecem sobre a entrada textual livre prevista no delta anterior; demais dados de apresentação continuam iguais.

## Risks / Trade-offs

- [Base inicial parcial e fontes de épocas diferentes] → Registrar recorte, data e fontes por registro; ampliar por nova versão pesquisada; não apresentar o cadastro como censo, disponibilidade de ofertas ou permissão de visita.
- [Lugares com nomes iguais] → IDs estáveis, rótulos com município, contexto territorial e backfill conservador. Não usar fuzzy matching para ligar ofertas.
- [Duas cópias do manifesto divergirem] → Teste de igualdade/checksum e atualização conjunta da versão; seed idempotente com IDs preservados.
- [Oferta offline usa localidade depois inativada] → Erro de campo na sincronização, conservação de dados e correção explícita pelo dono.
- [Catálogo público parcial] → Consulta remota filtrada, cursores isolados e aviso de conteúdo baixado no modo offline e no contador.
- [Falha entre passos do logout] → Marcador persistente, geração de sessão e gate de operações; recuperação no boot sem reativar perfil encerrado.
- [Token remoto permanece válido após logout offline] → Remover sua cópia utilizável local e não prometer revogação remota sem rede; tentativa restrita ao token capturado quando possível.
- [Convivência com mudança de ofertas em andamento] → Alterações aditivas; executar suas regressões relevantes; não reescrever os artefatos ou o código preexistentes durante a proposta.

## Migration Plan

1. Na implementação, criar manifesto/carga e testes de integridade dos 39 registros. Registrar a proveniência nas entradas, incluindo o recorte de janeiro/2026 da fonte municipal. Esta proposta não carrega o banco nem altera código.
2. Preparar backup e publicar primeiro a API: tabela/carga, colunas anuláveis com FKs, contrato novo e legado, localidades, filtro público e logout. Repetir a carga não duplica nem troca IDs. Usar comando/seed explícito também em ambiente existente; não executar todos os seeders demonstrativos em produção.
3. Executar backfill conservador em modo de relatório antes da escrita; revisar somente vínculos inequívocos e conservar os demais. Não bloquear a leitura de ofertas anteriores sem ID.
4. Publicar o app com schema 4 aditivo, snapshot inicial, atualização pública independente, select compartilhado, descoberta por ID, perfil e logout. Recuperar atualização interrompida sem alterar oferta/fila antiga.
5. Validar um serviço por categoria, cadastro offline, reabertura, sincronização, consulta por comunidade/município, paginação e seleção sem ofertas. Validar logout nos cinco perfis, token remoto, falhas de rede/armazenamento e troca de conta durante sincronização.
6. Executar testes Flutter direcionados e análise estática; testes PHPUnit de referências, catálogo público/privado e logout; Pint se houver PHP alterado. Revisar visualmente o perfil em tela pequena e fonte ampliada, comparando com a referência.
7. Rollback operacional: manter colunas/cadastro e contrato compatível, desativar o uso novo no cliente e preservar vínculos/dados. Não remover tabela/FKs/box nem fazer downgrade destrutivo do Hive depois de gravar dados. Um app anterior que não entende schema 4 pode exigir atualização corretiva; não prometer reversão binária sem validação.
