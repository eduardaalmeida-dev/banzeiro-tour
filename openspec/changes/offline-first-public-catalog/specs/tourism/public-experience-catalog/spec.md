# Spec Delta

## Purpose

Oferece ao turista uma vitrine pública de experiências reais, compartilhada
entre contas e disponível a partir do último conteúdo sincronizado offline.

## ADDED Requirements

### Requirement: Vitrine apresenta itens públicos reais
O sistema SHALL apresentar ao turista uma projeção unificada de saídas,
trilhas, artesanatos e refeições publicados por prestadores verificados, em
vez de experiências demonstrativas estáticas.

#### Scenario: Itens de contas diferentes estão publicados
- **WHEN** prestadores verificados de contas distintas possuem itens publicados
- **THEN** a vitrine turística apresenta os itens elegíveis de todas essas contas

#### Scenario: Item não publicado é consultado
- **WHEN** um item pertence a prestador pendente ou não está publicado
- **THEN** ele não é apresentado na vitrine pública do turista

### Requirement: Card expõe somente a projeção pública
O sistema SHALL apresentar em cada card categoria, título, nome público do
prestador, descrição ou localidade pública disponível, preço, disponibilidade,
imagem quando houver e data de atualização, sem expor dados privados.

#### Scenario: Turista visualiza uma experiência
- **WHEN** um item público é listado na vitrine
- **THEN** o card fornece informações suficientes para descoberta sem exibir telefone, e-mail ou metadados privados do prestador

#### Scenario: Imagem pública não está disponível
- **WHEN** a mídia de um item público não pode ser carregada
- **THEN** o card mantém título, preço e demais informações legíveis com uma representação visual alternativa

### Requirement: Busca, filtro e paginação da vitrine
O sistema SHALL permitir que o turista refine a vitrine por categoria e texto
de busca, e SHALL carregar resultados públicos em páginas sem duplicar itens
entre páginas ou atualizações.

#### Scenario: Turista filtra por categoria
- **WHEN** o turista seleciona uma categoria de experiências
- **THEN** a vitrine apresenta somente itens públicos daquela categoria

#### Scenario: Turista busca por título ou prestador
- **WHEN** o turista informa um trecho de título ou nome público do prestador
- **THEN** a vitrine apresenta os itens públicos correspondentes sem distinguir maiúsculas de minúsculas

#### Scenario: Próxima página é solicitada
- **WHEN** existem mais resultados públicos após a página atual
- **THEN** a vitrine carrega a próxima página sem repetir os itens já exibidos

### Requirement: Vitrine funciona com o último cache público
O sistema SHALL manter localmente a última versão sincronizada da vitrine e
SHALL permitir busca e filtros nesse conteúdo quando não houver rede,
identificando a possibilidade de desatualização.

#### Scenario: Turista explora sem conexão
- **WHEN** o turista abre a vitrine sem rede após uma sincronização anterior
- **THEN** o sistema apresenta os itens públicos em cache e informa que o conteúdo pode não estar atualizado

#### Scenario: Conteúdo público novo é sincronizado
- **WHEN** uma versão mais recente da vitrine pública é recebida
- **THEN** o cache local é atualizado e novos itens passam a participar de busca, filtros e paginação
