# Spec Delta

## Purpose

Fornecer uma base fixa e rastreável de localidades turísticas do Amazonas para padronizar a localização das ofertas e permitir a consulta geográfica consistente pelo turista, inclusive offline.

## ADDED Requirements

### Requirement: Cadastro fixo com identidade e proveniência
O sistema SHALL manter localidades com identificador estável, nome, tipo município/comunidade, UF AM, município associado, situação e fontes com data de consulta. Comunidades SHALL estar vinculadas ao município correto. A carga inicial SHALL conter os 28 municípios e as 11 comunidades relacionados no design, sem alegar cobertura exaustiva ou autorização de visitação.

#### Scenario: Mesma localidade nos dois fluxos
- **WHEN** um prestador consulta o select e um turista consulta as localidades
- **THEN** ambos encontram a mesma identidade e a mesma identificação por nome e município

#### Scenario: Fonte identifica apenas uma reserva
- **WHEN** uma fonte descreve uma reserva que abrange diferentes municípios, sem situar uma comunidade com segurança
- **THEN** o cadastro não atribui arbitrariamente essa comunidade a um município nem transforma a reserva em uma comunidade

### Requirement: Catálogo público pesquisável e controlado
O sistema SHALL permitir pesquisar localidades por nome ou município, ignorando diferenças de acento e caixa na busca. SHALL retornar identidades estáveis com rótulos que distingam homônimos. Prestadores e turistas SHALL não criar, renomear ou excluir localidades por esses fluxos; localidades inativas SHALL permanecer identificáveis para leitura histórica.

#### Scenario: Busca por nome sem acento
- **WHEN** a pessoa pesquisa “sao joao”
- **THEN** encontra São João do Tupé com indicação de Manaus, AM, sem precisar digitar o nome exato

#### Scenario: Texto fora do cadastro
- **WHEN** a pessoa digita um nome que não existe na base
- **THEN** a pesquisa informa ausência de resultados e não cria uma localidade nem aceita o texto como seleção

### Requirement: Localidade obrigatória nas quatro ofertas novas
Os formulários novos de barco, trilha, artesanato e refeição SHALL exigir uma localidade ativa por select pesquisável. O envio do contrato novo SHALL conter `location_version: 1` e `locality_id` válido. A API SHALL validar esse vínculo independentemente do cliente e SHALL derivar o texto de apresentação do cadastro canônico.

#### Scenario: Prestador cadastra em cada categoria
- **WHEN** um prestador seleciona uma localidade e confirma uma oferta válida no formulário de sua categoria
- **THEN** a oferta persiste o ID escolhido, o sincroniza e o devolve ao ser reaberta, preservando dados operacionais e autoria

#### Scenario: Seleção ausente ou inválida
- **WHEN** o cliente novo envia localidade vazia, inexistente, inativa ou um texto no lugar do identificador
- **THEN** o cadastro é recusado com erro no campo e o formulário preserva os valores preenchidos

#### Scenario: Localidade desativada após cadastro
- **WHEN** o dono abre uma oferta vinculada a uma localidade que se tornou inativa
- **THEN** vê a localidade anterior como indisponível e precisa selecionar uma ativa para confirmar uma nova edição pelo contrato novo

### Requirement: Localidade da oferta tem significado definido
A localidade SHALL representar o lugar de prestação ou retirada do serviço e, em barco, o local principal de embarque. Origem e destino textuais da rota SHALL permanecer independentes. A seleção geográfica SHALL não ser inferida do endereço do prestador, GPS simulado, origem, destino ou imagem.

#### Scenario: Barco cruza localidades
- **WHEN** o barqueiro cadastra uma viagem com embarque em Tumbira e destino em outra comunidade
- **THEN** escolhe Tumbira como localidade e o barco aparece no filtro de Tumbira e de seu município, mantendo o destino na descrição da rota

### Requirement: Distribuição e seleção offline
O sistema SHALL disponibilizar a mesma carga inicial fixa no aplicativo e na API e SHALL persistir atualizações válidas versionadas. A seleção SHALL funcionar sem rede, inclusive antes da primeira consulta remota. Falhas ou respostas antigas SHALL não substituir a última base válida. Uma seleção de localidade inativa SHALL ser invalidada com aviso.

#### Scenario: Primeiro uso sem internet
- **WHEN** um formulário ou a seleção turística é aberto sem conexão e sem download anterior
- **THEN** a base inicial embarcada permite escolher uma localidade válida sem digitar texto livre

#### Scenario: Atualização falha ou chega fora de ordem
- **WHEN** uma atualização é inválida, falha ou possui versão inferior à persistida
- **THEN** o cadastro local anterior permanece utilizável sem mistura parcial das duas versões

### Requirement: Descoberta por localidade selecionada
O cabeçalho de Explorar SHALL abrir uma consulta pesquisável da base fixa. O catálogo SHALL combinar localidade, categoria e busca. Município SHALL incluir ofertas diretamente vinculadas a ele e às suas comunidades; comunidade SHALL incluir apenas ofertas do seu ID. “Todas as localidades” SHALL remover o filtro. A preferência do turista SHALL ser preservada por conta.

#### Scenario: Seleção de comunidade
- **WHEN** o turista escolhe Tumbira e a categoria Trilhas
- **THEN** vê apenas trilhas vinculadas ao ID de Tumbira, com o cabeçalho atualizado e a busca textual ainda aplicável

#### Scenario: Seleção de município
- **WHEN** o turista escolhe Iranduba
- **THEN** vê ofertas vinculadas diretamente a Iranduba e às comunidades cadastradas nesse município, sem duplicatas

#### Scenario: Localidade ainda sem oferta
- **WHEN** o turista escolhe uma localidade fixa sem resultados salvos
- **THEN** encontra um estado vazio para essa seleção, com possibilidade de atualizar ou trocar de localidade, sem inclusão automática de ofertas de outro lugar

### Requirement: Paginação e cache respeitam o filtro
Consultas remotas por localidade SHALL filtrar antes de paginar e manter cursores separados por localidade, categoria e busca. O conteúdo salvo SHALL manter identidade pública, vínculo geográfico e contexto de consulta. Resultados de solicitações anteriores SHALL não substituir a seleção atual. O modo offline SHALL informar que apresenta somente conteúdo baixado.

#### Scenario: Oferta está depois da primeira página geral
- **WHEN** a primeira página geral não contém uma oferta de Tumbira, mas o servidor a possui e o turista seleciona Tumbira com rede
- **THEN** a consulta filtrada retorna essa oferta sem exigir baixar todas as páginas de outras localidades

#### Scenario: Troca rápida de localidade
- **WHEN** uma resposta de Iranduba chega depois de o turista escolher Manaus
- **THEN** o conteúdo pode atualizar o cache público com segurança, mas a lista, a contagem e o cursor ativos continuam correspondendo a Manaus

#### Scenario: Retorno do detalhe e reinício offline
- **WHEN** o turista retorna de um detalhe ou reabre o catálogo sem internet
- **THEN** o filtro selecionado continua coerente e o aplicativo não apresenta o cache parcial como cobertura completa da localidade

### Requirement: Transição conservadora do texto livre
O sistema SHALL preservar ofertas e filas legadas sem `locality_id`. A migração SHALL vincular automaticamente somente correspondências canônicas inequívocas com contexto suficiente. Nomes ambíguos ou não encontrados SHALL permanecer sem vínculo, acessíveis em Todas as localidades e no catálogo do dono; a próxima edição pelo cliente novo SHALL exigir seleção explícita.

#### Scenario: Nome legado sem contexto suficiente
- **WHEN** uma oferta antiga contém apenas um nome comum de comunidade ou texto desconhecido
- **THEN** o texto original é preservado e nenhum ID é atribuído por aproximação ou por padrão

#### Scenario: Prestador corrige uma oferta anterior
- **WHEN** o dono escolhe a localidade no select e salva a oferta antiga
- **THEN** a mesma oferta recebe o vínculo e passa a integrar o filtro geográfico após a sincronização

### Requirement: Compatibilidade de clientes e filas anteriores
A API SHALL continuar aceitando o contrato anterior sem o discriminador de localização. A omissão de `locality_id` em um payload legado SHALL não apagar vínculo canônico já existente nem deixar texto e vínculo contraditórios. A filtragem pública SHALL usar IDs e conservar a regra de publicação somente de ofertas elegíveis.

#### Scenario: Reenvio de fila anterior
- **WHEN** uma operação legada sem campos de localização é reenviada para uma oferta já vinculada
- **THEN** mantém seu vínculo canônico e o texto público coerente, preservando a identidade, os controles de versão e autorização existentes

#### Scenario: Oferta não elegível
- **WHEN** um registro não publicado ou de prestador não elegível pertence à localidade escolhida
- **THEN** ele continua ausente da consulta pública e de sua contagem
