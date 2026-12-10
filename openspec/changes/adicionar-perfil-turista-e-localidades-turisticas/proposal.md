# Proposal

## Why

Os cinco perfis ainda não oferecem um fluxo completo para sair da conta, e a aba Perfil do turista é apenas um aviso de funcionalidade indisponível. A descoberta de experiências também mostra uma localização fixa, sem ligação com os locais das ofertas; substituir o texto livre por uma base compartilhada permite filtrar serviços de forma consistente.

## What Changes

- Colocar “Sair da Conta” no final do conteúdo dos painéis de barqueiro, guia, artesã e cozinheira; no turista, disponibilizar a ação dentro de Meu Perfil, conforme a referência enviada.
- Encerrar a sessão local, limpar a navegação autenticada e retornar à tela inicial atual (`LoginView`), inclusive offline, preservando trabalhos pendentes por proprietário. Quando houver conexão, revogar somente o token atual.
- Criar Meu Perfil do turista com identidade real, ícone de ondas, três indicadores, atalhos de Passaporte Verde/Vouchers, botão de saída e navegação inferior. Vouchers e selos ficam indisponíveis até existir sua persistência; experiências mostra a quantidade de ofertas salvas da localidade escolhida, identificada como “Experiências disponíveis” e limitada ao catálogo baixado. Não reproduzir números ou verificação Cadastur fictícios.
- Criar uma base de dados fixa e versionada de localidades do Amazonas, com IDs estáveis, município, tipo, situação e fontes pesquisadas. A carga inicial proposta contém 28 municípios do recorte do Mapa do Turismo publicado no Plano Estadual 2026–2036 e 11 comunidades com evidência institucional/acadêmica. O inventário e os links estão em `design.md`; é uma seleção inicial, não um censo de todas as comunidades do estado.
- Substituir “Comunidade/localidade” como texto livre por um **select pesquisável obrigatório** nos quatro cadastros de ofertas. Tanto prestadores quanto turistas consultam o mesmo cadastro; usuários não criam localidades pelo formulário.
- Tornar a localidade do cabeçalho Explorar selecionável por uma lista pesquisável dessa base fixa. Aplicar o filtro por ID, combinado com categoria e busca; municípios incluem suas comunidades e localidades sem ofertas exibem estado vazio.
- Disponibilizar o cadastro e a seleção offline, com base inicial embarcada derivada da mesma carga da API e atualização persistida. Migrar ofertas anteriores de forma conservadora, sem converter nomes ambíguos em vínculos geográficos arbitrários.
- Preservar clientes e filas anteriores por um contrato aditivo: novos clientes enviam `locality_id` e `location_version: 1`; o texto `community` continua como compatibilidade legada, sem ser a chave de filtragem.
- Fora do escopo: mapa interativo, GPS real, criação de localidades por usuários, painel administrativo novo, reservas, pagamentos, emissão de vouchers/selos, histórico de experiências realizadas e integração Cadastur.

## Capabilities

### New Capabilities

- `identity/session-logout`: saída compartilhada dos cinco perfis, revogação do token atual quando possível e isolamento de dados e sincronização após a saída.
- `tourism/tourist-profile`: tela do perfil real do turista, indicadores honestos, atalhos e navegação preservada.
- `tourism/locality-catalog`: catálogo fixo pesquisável, rastreabilidade das fontes, distribuição offline e seleção por IDs nos cadastros e na descoberta de experiências.

### Modified Capabilities

Nenhuma spec principal existe no inventário (`openspec list --specs`). As capacidades novas complementam os deltas não arquivados de `identity/authenticated-profile`, `tourism/experience-discovery` e `provider/offer-presentation`. Esta mudança substitui expressamente a entrada livre de comunidade prevista na mudança `enriquecer-ofertas-e-detalhamento-turista` pelo select para clientes novos; mantém o contrato textual legado para compatibilidade. Os deltas anteriores permanecem intactos, e a conciliação deverá respeitar essa evolução ao arquivar.

## Impact

Afeta navegação Flutter, `RoleLandingPage`, `TouristExplorePage`, novo perfil turístico, quatro painéis e `OfferPresentationFields`; sessão, bootstrap, controller de prestadores, coordenador de sincronização, modelos, API remota e repositórios Hive. Na API Laravel, adiciona catálogo/carga idempotente, FKs anuláveis nas quatro ofertas, endpoint público de localidades, filtro público por localidade e endpoint autenticado de logout. Exige migrações aditivas, compatibilidade de filas/cache e testes de isolamento, paginação, formulários e navegação. Reutiliza HTTP, Hive e Secure Storage existentes, sem dependências novas.
