# Tasks

## 1. Base fixa de localidades e integridade

- [x] 1.1 Criar `api/database/data/tourist_localities.v1.json` com os 28 municípios e 11 comunidades do design, IDs estáveis, hierarquia, situação, fontes e data de pesquisa; verificar 39 IDs únicos, UF AM e pais municipais válidos em teste de integridade.
- [x] 1.2 Criar migração aditiva, modelo e seeder idempotente de `localities`, com vínculo de comunidade ao município e impedimento de exclusão referenciada; verificar repetição da carga sem duplicação ou troca de ID e rejeição de hierarquia inválida em testes PHPUnit.
- [x] 1.3 Incluir a cópia do manifesto em `assets/data/tourist_localities.v1.json` e registrá-la no Flutter; verificar igualdade de conteúdo/checksum e versão entre API e asset em teste, sem novas dependências.
- [x] 1.4 Implementar `GET /api/localities` com snapshot versionado, pesquisa normalizada e consulta por município; verificar acesso sem token, busca sem acentos, homônimos qualificados e inclusão de inativos no snapshot completo em testes de API.

## 2. Localidade canônica nas ofertas e compatibilidade da API

- [x] 2.1 Adicionar `locality_id` e `location_version` anuláveis às quatro tabelas de ofertas em nova migração, com índices/FKs e relações; verificar aplicação sobre banco de teste populado sem perda de ofertas, capas, autoria ou UUIDs.
- [x] 2.2 Adaptar requests e gravação do catálogo para o contrato `location_version: 1`, ID ativo e `community` derivado; verificar as quatro categorias, texto adulterado, ausência de seleção, ID inexistente/inativo e discriminador inválido em testes de feature.
- [x] 2.3 Preservar o caminho legado e vínculos canônicos quando payloads anteriores omitirem a localização nova; verificar criação antiga, reenvio de fila, PATCH antigo com outro texto e controles atuais de dono/versão em testes PHPUnit.
- [x] 2.4 Acrescentar vínculo/rótulos aos recursos privados e à projeção pública versão 2; verificar campos permitidos, identidade estável, ausência de dados privados e leitura de clientes anteriores nos testes de recursos/catálogo.
- [x] 2.5 Criar backfill específico idempotente com relatório antes da escrita e regras de correspondência explícitas; verificar rótulo qualificado, texto desconhecido, nomes comunitários ambíguos, repetição e atualização de versão sem alterar identidades em banco de teste.
- [x] 2.6 Aplicar `locality_id` à consulta pública antes da paginação, incluindo descendentes para município; verificar comunidade exata, município com filhos, ID inválido, ausência de ofertas, elegibilidade pública e oferta localizada além da primeira página geral em `PublicExperienceTest` ou teste dedicado.

## 3. Modelos, cache e atualização offline

- [x] 3.1 Estender modelos/serialização Flutter de apresentação e experiência pública com IDs e projeção geográfica opcional; verificar round-trip, leitura de mapas antigos e tolerância às projeções 1/2 em testes de modelos existentes.
- [x] 3.2 Migrar Hive 3 para 4 com snapshot de localidades e repositório integrado ao bootstrap; verificar migração/reabertura, primeira abertura offline usando asset e preservação de outbox, imagens e catálogos em testes de banco/repositórios.
- [x] 3.3 Implementar refresh público do snapshot com validação e troca completa por versão; verificar resposta malformada, hierarquia inválida, versão regressiva, interrupção e ausência de rede mantendo a última base válida em testes de transporte/repositório.
- [x] 3.4 Persistir preferência geográfica por conta e escopo público separado; verificar restauração, ausência de preferência, localidade inativada e troca entre duas contas sem transferência da seleção em testes de estado/repositório.

## 4. Select pesquisável nos quatro cadastros

- [x] 4.1 Criar seletor compartilhado por ID e substituir o campo livre em `OfferPresentationFields`; verificar busca sem acentos, rótulo com município, inexistência de criação por digitação, carregamento/falha e seleção offline em testes de widget.
- [x] 4.2 Integrar seleção e validação aos formulários de barco, trilha, artesanato e refeição, mantendo `community` como rótulo compatível; verificar cadastro, reabertura e payload geográfico nas quatro categorias nos testes de formulários/controller.
- [x] 4.3 Tratar edição de legado sem vínculo e localidade inativa, exibindo texto anterior e exigindo seleção explícita; verificar manutenção do formulário após erro, identidade/versão da oferta e ausência de inferência por rota/GPS em testes de edição e persistência.

## 5. Descoberta turística por localidade

- [x] 5.1 Propagar o filtro em `CatalogRemoteClient`, `RemoteCatalogApi`, `SyncCoordinator` e `SyncPuller`, isolando cursores por localidade/categoria/busca; verificar URLs, primeira página ao trocar filtro, load-more e manutenção do fluxo sem filtro em testes de serviços.
- [x] 5.2 Substituir o cabeçalho fixo de `TouristExplorePage` pela consulta do catálogo de localidades, incluindo Todas e localidades sem oferta; verificar comunidade, município com filhos, busca/categoria combinadas e estado vazio em testes da tela.
- [x] 5.3 Proteger respostas fora de ordem e filtrar o cache público por IDs com indicação de conteúdo baixado; verificar troca rápida de localidade, deduplicação, legado sem vínculo e funcionamento offline em testes de controller/tela.
- [x] 5.4 Conservar seleção, páginas e posição ao abrir/voltar do detalhe e restaurar a preferência ao reabrir; verificar os fluxos nos testes de navegação de Explorar/detalhe e reabertura offline.

## 6. Encerramento compartilhado de sessão

- [x] 6.1 Criar `POST /api/logout` autenticado revogando apenas o token corrente; verificar 204, 401, token encerrado recusado e preservação de outra sessão em teste PHPUnit dedicado.
- [x] 6.2 Acrescentar limpeza do ponteiro de perfil ativo, marcador durável de saída e desativação das listas/repositórios privados no controller; verificar que limpar sessão não remove ofertas, mídia ou outbox nos testes de sessão/repositório/controller.
- [x] 6.3 Implementar transição de logout serializada com login/cadastro e token explícito para revogação limitada por timeout; verificar saída offline, duplo toque, 401, falha remota, falha de armazenamento e nova conta durante a revogação em testes de serviço.
- [x] 6.4 Invalidar gerações e bloquear novos envios privados durante a saída, cobrindo respostas de perfil, puller, dispatcher e reload; verificar ausência de reativação ou envio cruzado em `sync_coordinator_test.dart` e testes de isolamento existentes.
- [x] 6.5 Adaptar bootstrap, restauração e retomada para respeitar o marcador de saída, recuperar limpeza interrompida e manter consulta pública; verificar reinício nos pontos de falha e nova autenticação do dono com fila preservada em testes de integração local.
- [x] 6.6 Criar botão compartilhado e colocá-lo ao final dos quatro painéis de prestador, limpando a pilha para `LoginView`; verificar catálogo vazio/preenchido, rolagem, estado ocupado e Voltar após saída nos testes dos quatro painéis.

## 7. Meu Perfil e navegação do turista

- [x] 7.1 Introduzir contêiner de abas Explorar/Perfil com estado preservado, usando `TouristBottomNavigation`; verificar destino de `RoleLandingPage`, aba ativa, alternância sem duplicar rotas e bloqueio de perfil privado no modo público nos testes de navegação.
- [x] 7.2 Construir Meu Perfil com nome real, avatar de ondas, cartões e atalhos conforme a imagem, sem selo Cadastur sem comprovação; verificar identidade online/offline, fallback vinculado à sessão, carregamento/falha e ausência de dados demonstrativos em testes de widget.
- [x] 7.3 Implementar contador de experiências públicas únicas salvas no filtro geográfico, independente de busca/categoria, e placeholders explícitos para vouchers/selos; verificar contagem por município/comunidade, zero válido, erro de leitura e atualização após refresh em testes do perfil.
- [x] 7.4 Conectar saída turística ao fluxo compartilhado e manter avisos reais nos atalhos futuros; verificar retorno à tela inicial, pilha limpa e ausência de emissão simulada em testes de navegação/perfil.
- [x] 7.5 Revisar visualmente perfil, seletores e botões em tela estreita e texto ampliado; registrar no resultado da implementação a comparação com a referência e verificar ausência de overflow e ações alcançáveis.

## 8. Verificações de integração da mudança

- [x] 8.1 Validar o fluxo por categoria: selecionar localidade fixa, salvar offline com capa, reiniciar, sincronizar e consultar em conta turista por comunidade/município; comprovar dados reais, seleção preservada e cache offline nos testes de integração e em ensaio com API local.
- [x] 8.2 Validar saída nos cinco perfis com rede e sem rede, consulta pública após saída, troca de conta com operação em andamento e reentrada do dono original; comprovar ausência de vazamento e preservação de pendências em testes integrados e ensaio do aplicativo.
- [x] 8.3 Executar testes Flutter e PHPUnit direcionados às áreas alteradas, `flutter analyze` e Pint para PHP modificado; registrar comandos/resultados e limitações verificadas, incluindo regressões de enriquecimento de ofertas e migração, sem marcar ensaios não executados como concluídos.

## Workflow follow-up

- Quando a implementação estiver concluída e revisada, reconciliar a evolução do select com o delta de `provider/offer-presentation` ao consolidar specs, sem restaurar a obrigatoriedade de texto livre para clientes novos.
- Arquivar somente após finalizar a implementação e suas verificações; arquivamento não faz parte desta proposta.
