# Tasks

As tarefas são marcadas somente após implementação e verificação. Executar em ordem de dependência; cada grupo inclui suas verificações. Contratos e decisões estão em `design.md`; critérios de aceitação estão nas duas specs.

## 1. Modelo remoto e compatibilidade do cadastro

- [x] 1.1 Criar migração Laravel aditiva com campos de apresentação nas quatro tabelas, `trails.price` anulável e vínculos de capa com `catalog_media`, sem editar a migração original. Verificar em teste de migração com registros anteriores que UUID, autoria, versões, contadores e preços permanecem e dados desconhecidos continuam nulos.
- [x] 1.2 Estender modelos, casts, preenchimento permitido, `UpsertCatalogItemRequest` e `CatalogItemResource` para o contrato `presentation_version: 1`, limites textuais, preço e unidade por categoria. Verificar POST/PATCH/GET dos quatro tipos, preço de trilha e erros 422 no PHPUnit, conservando envelopes e regras operacionais.
- [x] 1.3 Preservar payloads antigos, campos novos omitidos e idempotência por dono/UUID; impedir downgrade e apagamento de apresentação por payload legado. Verificar testes que criam com cliente antigo, enriquecem com cliente novo e atualizam novamente com payload antigo, incluindo PATCH desatualizado com 409.
- [x] 1.4 Atualizar os contratos de catálogo em `api/README.md` com campos, unidades, limites, envelopes e compatibilidade. Verificar exemplos contra os testes das tarefas 1.2–1.3 e executar os testes de schema/autorização alterados.
- [x] 1.5 Introduzir UUID público único e imutável por categoria, com migração dos registros existentes, geração no servidor e referência pública separada do UUID privado por conta. Verificar colisão entre donos, impossibilidade de alteração pelo cliente, preservação de versões/filas e resolução inequívoca das capas em testes de migração, contrato e mídia.

## 2. Mídia remota e associação segura de capa

Depende do modelo e contrato do grupo 1.

- [x] 2.1 Generalizar upload para capa nas quatro categorias com `role`, `item_version`, MIME real e limite de 5120 KiB, usando disco privado e vínculo canônico. Verificar criação de arquivo e associação em testes com `Storage::fake`, incluindo rejeição de formato/tamanho e preservação da foto anterior após falha.
- [x] 2.2 Tornar associação e versão da oferta transacionais e idempotentes, devolvendo mídia e `item` canônico; manter contrato antigo de upload sem sobrepor capa nova. Verificar primeira resposta, reenvio após resposta perdida, reenvio simultâneo, conflito de versão, UUID usado em outro item e reenvio de capa já superada sem duplicação de arquivo.
- [x] 2.3 Adicionar leitura binária controlada da capa atual pela identidade pública e UUID da mídia. Verificar download público apenas de oferta publicada/verificada, leitura pelo dono, 404 para item alheio privado/mídia superada e ausência de caminhos internos, token ou metadados privados na resposta.
- [x] 2.4 Criar backfill retomável das mídias legadas gerenciadas conforme `design.md`, preservando bytes até validar a cópia e o vínculo. Verificar execução repetida, interrupção, arquivo ausente, `photo_path` não resolvido e isolamento por dono em testes sem acesso a arquivos reais de produção.
- [x] 2.5 Documentar upload, leitura de capa, backfill e reversão em `api/README.md`; verificar exemplos contra testes, executar PHPUnit de mídia/autorização e aplicar Pint aos arquivos PHP alterados.

## 3. Projeção pública completa

Depende dos grupos 1 e 2.

- [x] 3.1 Estender `PublicExperienceController` e `PublicExperienceResource` com descrição própria, comunidade, identificação pública real, preço/unidade, revisão da imagem e `details` por categoria. Verificar em `PublicExperienceTest` os valores reais das quatro categorias, a separação entre oferta/perfil e o fallback dos dados antigos, mantendo filtros de publicação/verificação.
- [x] 3.2 Aplicar lista pública permitida e timestamp que considere alterações do item, capa e identidade pública; não expor coordenadas, telefone, e-mail, metadados privados ou referências locais. Verificar igualdade card/detalhe no contrato, atualização de capa/prestador e ausência recursiva desses campos nos testes do feed.
- [x] 3.3 Preservar busca, categorias, cursor e envelopes com os novos campos e migrar a identidade pública conforme a tarefa 1.5; atualizar exemplos públicos em `api/README.md`. Verificar paginação e busca existentes e executar os testes de catálogo público afetados.

## 4. Modelos Flutter, Hive e persistência recuperável

Depende dos contratos consolidados nos grupos 1–3; reutiliza os repositórios e boxes atuais.

- [x] 4.1 Estender modelos, serialização e `copyWith` de ofertas e projeção pública, com campos opcionais legados, preço de trilha, unidades e referências separadas de capa local/remota. Verificar round-trip dos quatro modelos e mapas antigos nos testes de domínio, inclusive que `copyWith` não perde apresentação ao atualizar estoque ou porções.
- [x] 4.2 Implementar schema Hive 3 e boxes genéricas de imagens privadas/públicas, mantendo compatibilidade com `craft_images` e quarentena de registros sem dono. Verificar v1→v2→v3, v2→v3, repetição/interrupção da migração e reabertura em `local_database_test.dart`, preservando autoria, fila e bytes.
- [x] 4.3 Generalizar o repositório de imagens com chaves por dono/tipo/item/mídia e leitura legada autorizada. Verificar gravação/leitura após fechar Hive e negativa de acesso a bytes de outro dono em testes de repositório.
- [x] 4.4 Integrar dados, bytes e fila a uma confirmação local com intenção recuperável, revisão e dependência de upload; recuperar `syncing` interrompido sem trocar o dono. Verificar falhas injetadas entre cada gravação, reinício/recuperação, clique repetido e ausência de ofertas ou filas duplicadas em testes de persistência e controller.
- [x] 4.5 Atualizar a seção offline do `README.md` com comportamento da migração e limites da reversão, sem anunciar funcionalidades ainda não concluídas. Verificar correspondência com os testes do grupo 4 e executar os testes Flutter de modelos e armazenamento afetados.

## 5. Formulários de oferta e seleção de capa

Depende do grupo 4.

- [x] 5.1 Extrair seleção/prévia de `CraftPhotoPicker` em componente compartilhado, preservando injeção de dependências e recuperação Android; validar bytes/formato/tamanho e atualizar descrições iOS. Verificar com fakes câmera, galeria, troca, cancelamento, permissão negada, câmera ausente e recuperação atribuída à oferta correta.
- [x] 5.2 Acrescentar título público, descrição, comunidade, capa opcional e unidade explícita aos quatro formulários, mais preço no formulário de trilha. Verificar limites e obrigatórios, descrições independentes em duas ofertas do mesmo dono e preservação dos campos operacionais em testes de formulário por categoria.
- [x] 5.3 Reutilizar os formulários no modo de edição/complemento, com acesso a partir do item no painel do dono; preservar UUID, versão, contadores e capa confirmada quando não trocada. Verificar enriquecimento de oferta antiga sem criar outra e que a conta incorreta não consegue abrir/confirmar sua edição.
- [x] 5.4 Comunicar “salvo localmente/pendente de sincronização” somente após a confirmação durável e manter valores após erro; preservar bloqueio de envio duplicado. Verificar testes de feedback, falha parcial, cancelamento e nova tentativa nos formulários alterados.

## 6. Transporte e sincronização dos dados e imagens

Depende dos grupos 2, 4 e 5.

- [x] 6.1 Estender `CatalogRemoteClient`/`RemoteCatalogApi` para novos campos, upload com versão e nome/extensão de arquivo corretos, removendo campos exclusivamente locais do payload. Verificar JSON e multipart reais em testes com cliente HTTP fake, incluindo 401, 409, 422 e timeout.
- [x] 6.2 Fazer `SyncDispatcher` respeitar a dependência de upsert antes do upload e reconciliar o canônico de mídia nas quatro categorias sem perder bytes locais. Verificar criação falha/conflituosa sem tentativa de upload, retomada posterior e resposta perdida com reenvio idempotente em `sync_dispatcher_test.dart`.
- [x] 6.3 Preservar revisões locais novas contra ACK antigo de cadastro ou mídia, inclusive POST repetido que exige PATCH posterior; remover somente a operação confirmada. Verificar edição e troca de capa durante requisição e conservação da operação sucessora em testes de dispatcher/repositório.
- [x] 6.4 Estender pull próprio para conservar referências locais e não sobrescrever edições pendentes; validar dono e geração da sessão antes de ler/enviar mídia ou aplicar resposta. Verificar troca de conta em voo e isolamento de perfil/fila/bytes nos testes de puller/coordinator/controller.
- [x] 6.5 Expor erro corrigível de validação sem descartar dados e manter retry/backoff transitório existente. Verificar que 422 permite corrigir o formulário, falha de rede pode ser reenviada e 401 não move a operação para outra conta; executar os testes de serviços alterados.

## 7. Cache público completo e capas offline

Depende dos grupos 3, 4 e 6.

- [x] 7.1 Estender repositório público com lookup por identidade, dados específicos, `cached_at` e merge sem regressão; tratar cache antigo sem confundir descrição do perfil com descrição da oferta. Verificar round-trip, itens com títulos iguais e compatibilidade de mapas antigos nos testes de repositório/puller.
- [x] 7.2 Persistir bytes públicos por oferta/revisão via HTTP, com validação de origem, formato, tamanho, timeout e orçamento de 50 MiB; separar falha da imagem da gravação de texto. Verificar reabertura sem rede, download falho, revisão substituída, limite atingido, nova tentativa e que limpeza pública não remove mídia privada pendente.
- [x] 7.3 Distinguir refresh da primeira página de carregar mais, preservando deduplicação por ID e cursor por escopo. Verificar que uma oferta já salva atualiza preço/descrição/capa ao sincronizar e que páginas adicionais não duplicam itens; executar testes de puller e coordinator afetados.
- [x] 7.4 Implementar componente de imagem pública que compartilha os bytes persistidos entre card e detalhe com fallback acessível. Verificar imagem salva após reinício, arquivo inválido, ausência de bytes e referência a capa nova ainda não baixada, sem depender de `Image.network` em memória.

## 8. Página detalhada e continuidade de navegação

Depende do grupo 7.

- [x] 8.1 Tornar o card acionável e criar página de detalhe baseada somente na projeção pública e identidade estável. Verificar toque em cada categoria, título/capa/comunidade/preço coerentes, descrição completa, prestador real e estado de identidade ausente em testes de widget.
- [x] 8.2 Renderizar atributos por categoria e estados de dados antigos, data do cache e possível desatualização, sem dados demonstrativos nem privados. Verificar matriz das quatro categorias, preço de trilha antigo ausente e ausência de coordenadas, avaliações, selos e avatar inventado.
- [x] 8.3 Preservar a instância do catálogo, busca, filtro, páginas e rolagem com push/pop. Verificar retorno pelo botão e pelo sistema após pesquisar, filtrar, carregar mais e rolar, inclusive perdendo rede enquanto o detalhe está aberto.
- [x] 8.4 Criar barra inferior com preço unitário e “Agendar Experiência Direta”, handler substituível por RF03 e mensagem provisória definida na spec. Verificar online/offline e quatro categorias, comprovando nenhuma chamada de reserva, voucher, data/quantidade fixa, mudança de contador ou nova operação persistida.
- [ ] 8.5 Adaptar conteúdo e barra a área segura, tela pequena, texto ampliado e leitor de tela. Verificar testes de widget sem overflow com título/descrição longos e inspeção visual do hero, atributos e barra em emulador.
- [x] 8.6 Adicionar “Consultar catálogo salvo” à tela inicial e navegação pública somente de leitura, com retorno ao login e estado sem cache. Verificar inicialização/reinício sem rede sem consulta autenticada obrigatória e sem acesso a perfis/painéis/fila privados; atualizar testes de login/navegação afetados.
- [x] 8.7 Atualizar `README.md` com consulta offline, limites de cache e comportamento provisório do botão, distinguindo recursos reais de RF03 futuro. Verificar o texto contra os testes de catálogo/detalhe e executar os testes Flutter das telas alteradas e `flutter analyze`.

## 9. Integração entre cadastro, publicação e consulta

Depende de todos os grupos anteriores; estas verificações complementam os testes específicos já concluídos.

- [x] 9.1 Ampliar a cobertura de `offline_first_isolated_profiles_test.dart` em `enriched_offers_offline_test.dart` para as quatro categorias com capa: salvar offline, fechar/reabrir, sincronizar, baixar em armazenamento de turista separado e consultar detalhes sem rede. Verificar dados reais e bytes, UUID único, ausência de privados e preservação da fila de outra conta.
- [x] 9.2 Executar os conjuntos direcionados de testes Flutter/API e checks exigidos pelos arquivos alterados; registrar comandos e resultados no relatório de implementação. Verificar todos os cenários das specs com os testes correspondentes, sem tratar status dos artefatos como execução de testes.
- [ ] 9.3 Realizar ensaio em dois dispositivos/emuladores com API e mídia reais, câmera/galeria e contas distintas: cadastro offline → reinício → upload → catálogo turista → detalhes → perda de rede → retorno preservado → reinício e consulta salva. Registrar evidências de dados/imagem, URL alcançável e ação provisória sem reserva, incluindo nova tentativa após upload interrompido.
- [ ] 9.4 Ensaiar rollout API antes do app e recuperação de migração interrompida em ambiente de teste populado; revisar o procedimento de reversão sem perda de trabalho pendente. Verificar banco, arquivos e Hive após o ensaio e registrar limitações de plataforma observadas.

## Decisão sobre identidade pública

Em 2026-12-09, o teste `PublicExperienceTest::test_public_identity_distinguishes_offers_with_the_same_client_uuid_from_different_owners` reproduziu uma colisão: duas trilhas válidas, de donos diferentes e com o mesmo `client_uuid`, recebem o mesmo ID público. A unicidade atual é por `(user_id, client_uuid)`, mas o desenho exige conservar IDs públicos `tipo:clientUuid`. O cache público usa esse ID como chave e não consegue distinguir essas ofertas.

O usuário delegou a escolha conforme o artigo do projeto. Após ler os Quadros 2 e 3 e a seção 3.5, foi escolhido UUID público próprio, separado do UUID privado por conta, conforme a seção 2.1 de `design.md`. O artigo não exige esse formato; a decisão apoia RF06/RF08 e RNF03/RNF04. A tarefa 1.5 registra a implementação e os grupos 4 e 7 incluem a preservação e reconciliação do cache legado. O bloqueio decisório está resolvido; o teste reprodutor passou, junto dos testes de migração, contrato e mídia que verificam a tarefa 1.5.
