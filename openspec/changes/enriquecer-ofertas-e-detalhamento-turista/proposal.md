# Proposal

## Why

As ofertas atuais não reúnem os dados necessários para uma apresentação pública completa: trilhas não têm preço, apenas artesanato captura imagens e o catálogo Flutter não abre detalhes. Completar essa ligação entre cadastro, publicação e consulta permitirá ao turista conhecer a oferta real, inclusive com dados previamente sincronizados sem internet.

## What Changes

- Ampliar os quatro cadastros com título público, descrição própria da oferta, comunidade/localidade e capa opcional por câmera ou galeria com prévia; incluir preço de trilha e explicitar a unidade de cobrança por categoria, preservando os campos operacionais existentes.
- Definir obrigatoriedade para novos cadastros, preenchimento de ofertas antigas pelo dono e migrações aditivas no Laravel e no Hive, sem atribuir dados fictícios ou alterar a autoria de registros legados.
- Estender os contratos privados e a projeção pública existente com os dados reais necessários ao detalhe, mantendo autorização, verificação do prestador, idempotência e proteção de informações privadas.
- **BREAKING:** substituir a identidade pública baseada no UUID privado por `tipo:public_uuid`, único por categoria e imutável. Preservar `client_uuid` por conta para operações offline e migrar o cache público sem perder o conteúdo salvo antes da reconexão.
- Generalizar a persistência de mídia e o upload existentes para as quatro categorias; persistir também imagens públicas baixadas para consulta offline, com alternativa visual quando ausentes.
- Abrir uma página Flutter ao tocar no card, com imagem, dados comerciais, identificação pública do prestador e informações específicas da categoria; voltar preservando busca, filtros e posição da lista.
- Incluir barra inferior inspirada em `DetailScreen.tsx`, exibindo preço unitário e “Agendar Experiência Direta”. Nesta mudança o toque apenas informa que o agendamento ainda não está disponível; preparar um ponto de integração futuro com RF03, sem reservas, vouchers, datas, quantidades ou totais simulados.
- Permitir acesso somente de leitura ao catálogo público salvo a partir da tela inicial sem conexão, sem liberar painéis privados.
- Manter fora do escopo reservas completas, pagamentos, avaliações, Passaporte Verde e geolocalização real.

## Capabilities

### New Capabilities

- `provider/offer-presentation`: dados públicos próprios das quatro ofertas, validação, compatibilidade, mídia, publicação e persistência/sincronização desses dados.
- `tourism/experience-details`: consulta pública detalhada por categoria, navegação preservada, consulta offline e comportamento provisório da ação de agendamento.

### Modified Capabilities

Nenhuma especificação principal está disponível: `openspec list --specs` não encontrou specs em `openspec/specs/`. As novas capacidades complementam, sem substituir, os deltas ainda não arquivados de `provider-catalog-registration`, `provider/remote-catalog-publication`, `sync/offline-data-sync` e `tourism/public-experience-catalog`. A implementação existente é a base de reaproveitamento; a ausência de specs principais não significa ausência de funcionalidades.

## Impact

Afeta os modelos e formulários Flutter, repositórios Hive, fila de mídia, `RemoteCatalogApi`, `SyncDispatcher`, `SyncPuller`, catálogo turístico, inicialização/navegação pública e permissões de imagem já configuradas no iOS. Na API, envolve migrações novas, modelos, requests, resources, publicação e vínculo de capa em `catalog_media`, mantendo as rotas atuais. Não exige novas dependências como decisão inicial: reutiliza `image_picker`, Hive e HTTP existentes.

Os testes existentes de cadastro, persistência, sincronização, autorização e feed serão estendidos com detalhes, upload nas quatro categorias, cache de imagem e retorno ao catálogo. O endereço Bolt não ficou acessível na consulta desta proposta; os arquivos locais `prototype/bolt-react/src/screens/DetailScreen.tsx` e `CatalogScreen.tsx` foram lidos como referência. O comportamento demonstrativo de reserva do protótipo será excluído da implementação.
