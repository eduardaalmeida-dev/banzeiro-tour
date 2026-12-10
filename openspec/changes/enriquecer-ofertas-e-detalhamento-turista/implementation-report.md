# Verificação da implementação

Data: 2026-12-09. Schema: `spec-driven`. A mudança permanece aberta para os ensaios manuais das tarefas 8.5, 9.3 e 9.4.

## Decisão orientada pelo artigo

Foi adotado UUID público gerado no servidor, distinto do `client_uuid` privado por conta. Os IDs inteiros internos e UUIDs privados existentes foram preservados. O artigo não determina UUIDs: a escolha evita colisão entre contas e dá uma referência estável ao catálogo offline e ao futuro RF03, apoiando RF06, RF08, RNF03 e RNF04 descritos nos Quadros 2 e 3 e na seção 3.5. Autorização permanece nas políticas e nos vínculos de autoria; conhecer um UUID não autoriza acesso privado.

## Resultados executados

| Verificação | Comando | Resultado final |
| --- | --- | --- |
| Flutter completo | `flutter test --no-pub --reporter compact` | 153 testes aprovados |
| Build Android | `flutter build apk --debug --no-pub` | APK compilado e instalado no Pixel 7 preservando os dados existentes |
| Análise Dart | `dart analyze lib test` | Nenhum problema encontrado |
| Análise Flutter | `flutter analyze --no-pub` | Nenhum problema encontrado |
| API completa | `php artisan test --compact` em `api/` | 59 testes aprovados; 591 asserções |
| Formatação PHP | `vendor\bin\pint.bat --dirty --format agent` em `api/` | Aprovada |
| Artefatos OpenSpec | `openspec.cmd validate enriquecer-ofertas-e-detalhamento-turista --strict` | Válidos |
| Diff | `git diff --check` | Sem erros de whitespace |

No Windows, os testes Flutter foram executados pelo `dart.exe` do SDK e `flutter_tools.snapshot`, equivalentes aos comandos acima. Não foram instaladas novas dependências do projeto. Um teste antigo de formulário precisou ser atualizado para preencher os campos públicos obrigatórios; a suíte completa foi repetida e passou. Nenhuma migração ou backfill foi executado no banco de desenvolvimento ou produção.

## Cobertura e evidências

| Área | Evidência principal | Comportamento comprovado |
| --- | --- | --- |
| Migração e contratos | `CatalogPresentationMigrationTest`, `CatalogPresentationTest`, `CatalogSchemaTest`, `CatalogAuthorizationTest` | Preservação dos registros anteriores, quatro categorias, preço de trilha, compatibilidade com payload legado, 422/409 e autorização |
| Identidade pública | `PublicExperienceTest`, `CatalogPresentationMigrationTest`, `CatalogCoverTest` | Mesmo UUID privado em contas distintas produz referências públicas e capas distintas; UUID público não é escolhido pelo cliente |
| Mídia e concorrência | `CatalogCoverTest`, `CatalogConcurrentCoverTest`, `BackfillCatalogCoversTest` | MIME/tamanho, vínculo e leitura controlada, reenvio, capa superada, cópia/backfill repetível; dois processos simultâneos recebem 201/200 com uma mídia e um incremento de versão |
| Dados públicos | `PublicExperienceTest`, `offer_presentation_test.dart`, `offer_presentation_storage_test.dart` | Valores reais e atributos por categoria, campos permitidos, descrição da oferta separada do perfil, legado e merge de identidades sem colisão |
| Persistência e isolamento | `local_database_test.dart`, `offer_local_commit_test.dart`, `offer_presentation_storage_test.dart` | Schema 3, bytes por conta, registros sem dono separados, interrupções entre gravações, recuperação e reabertura, fila de outra conta intacta |
| Formulários | `catalog_forms_test.dart`, `offer_presentation_fields_test.dart`, `operation_feedback_test.dart` | Obrigatórios/limites, duas descrições independentes, câmera/galeria e erros simulados, cancelamento, recuperação confirmada para o rascunho original, edição das quatro categorias e proteção de autoria/versão/contadores/capa |
| Transporte | `remote_catalog_api_test.dart`, `enriched_remote_api_test.dart` | Envelope real da API, JSON sem referências locais, multipart PNG/extensão/versão, 401/409/422 e timeout; download sem token, origem permitida, bloqueio de redirect e validação/limite de imagem |
| Sincronização | Testes de dispatcher/puller/coordinator e `enriched_offers_offline_test.dart` | Upsert antes da capa, falha sem upload, ACK perdido, POST repetido seguido de PATCH, edições/capas novas contra ACK antigo, troca de sessão e correção de 422 |
| Consulta offline | `enriched_offers_offline_test.dart`, `experience_detail_page_test.dart` | Quatro categorias salvas offline, reinício, envio, armazenamento separado do turista, reinício sem rede com texto/bytes; refresh inicial versus próxima página, retry de imagem, orçamento e revisões |
| Interface pública | `experience_detail_page_test.dart`, `tourist_explore_page_test.dart`, testes de login | Detalhe por ID, dados/ausências reais, imagem persistida/fallback, texto ampliado em 320 px, retorno por UI/sistema com busca/filtro/página carregada/rolagem, acesso público pelo login sem restaurar identidade privada |
| Ação provisória | `experience_detail_page_test.dart` | Quatro categorias exibem o aviso definido sem rede, reserva, voucher, contador alterado ou operação persistida |

## Pendências que impedem concluir e arquivar

- **8.5:** testes automatizados de tela pequena e texto ampliado passaram; falta inspeção visual e com leitor de tela em emulador/dispositivo.
- **9.3:** falta ensaio em dois dispositivos com API e mídia reais, incluindo câmera/galeria, interrupção de upload, perda de rede e URL alcançável. A consulta inicial de AVDs estava limitada pelas permissões do sandbox. Na continuidade, a consulta com permissão encontrou `Pixel_7` (API 35) e `Medium_Phone_API_37.0`; o Pixel 7 foi iniciado e recebeu o APK atualizado. A API local foi iniciada e o aplicativo executou a sincronização descrita abaixo. O ensaio completo com dois dispositivos e mídia continua pendente.
- **9.4:** testes isolados de migração e recuperação passaram; falta ensaio integrado de rollout API antes do app e reversão em ambiente de homologação populado, preservando banco, arquivos e trabalho Hive pendente. A execução em iOS também não foi verificada neste ambiente Windows.

Reservas completas, pagamentos, avaliações e Passaporte Verde permanecem fora desta mudança. O botão padrão somente informa que o agendamento não está disponível. Não foram criados vouchers ou reservas demonstrativas.

## Continuidade no emulador

O Pixel 7 foi aberto com `-gpu swiftshader -no-snapshot` após falha gráfica na inicialização por snapshot. O ADB foi reiniciado fora do sandbox para permitir a autorização do dispositivo. A atividade `com.example.banzeiro_tour/.MainActivity` iniciou com `Status: ok`. A instalação usou `adb install -r`, preservando os dados; nenhuma migração do banco local da API foi executada nesta continuidade.

## Ambiente Laravel e sincronização

Na solicitação seguinte, `php artisan migrate:status --no-interaction` confirmou que as duas migrações da mudança já estavam aplicadas no PostgreSQL local. `php artisan migrate --no-interaction` retornou `Nothing to migrate`; nenhum reset, seeder ou alteração de credenciais foi executado.

A API foi iniciada em segundo plano com `php artisan serve --host=127.0.0.1 --port=8000 --no-reload --no-interaction`. O endpoint `/api/experiences` respondeu HTTP 200 com quatro ofertas de trilha e `identity_version: 2`. O banco não continha registros em `catalog_media`, portanto não foi necessário executar backfill de arquivos.

O retorno do aplicativo ao primeiro plano acionou o `SyncCoordinator` existente. O log do servidor confirmou a sequência `/api/me` → `/api/me/catalog/trails` → `/api/experiences`, correspondente à sincronização do perfil ativo, catálogo próprio e catálogo público. A leitura do catálogo próprio exige que a consulta de perfil tenha sido autenticada e processada pelo aplicativo. Não foram observados uploads ou escritas de ofertas nesse ciclo; este registro não comprova o ensaio de fila com mídia da tarefa 9.3.
