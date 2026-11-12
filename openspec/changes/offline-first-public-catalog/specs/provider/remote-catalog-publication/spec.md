# Spec Delta

## Purpose

Permite que prestadores mantenham catálogos próprios offline e publiquem itens
autorizados para compartilhamento entre contas e dispositivos.

## ADDED Requirements

### Requirement: Catálogo possui autoria do prestador
O sistema SHALL associar cada saída de barco, trilha, peça de artesanato e
refeição a uma única conta de prestador e SHALL conservar essa autoria nas
versões local e remota do item.

#### Scenario: Prestador cria um item
- **WHEN** um prestador confirma um item válido em seu formulário
- **THEN** o item fica associado à conta autenticada do prestador antes de ser sincronizado

#### Scenario: Outro prestador consulta o próprio painel
- **WHEN** outro prestador abre um painel do mesmo tipo de catálogo
- **THEN** o sistema não apresenta nem permite alterar os itens privados pertencentes à primeira conta

### Requirement: Prestador administra somente o próprio catálogo
O sistema SHALL permitir que uma conta de prestador consulte e altere somente
os recursos de catálogo de sua autoria, e SHALL rejeitar uma operação remota
que tente usar a identidade de outro proprietário.

#### Scenario: Alteração autorizada
- **WHEN** o dono sincroniza uma alteração de um item próprio
- **THEN** o servidor aceita a alteração e devolve a versão canônica do recurso

#### Scenario: Alteração de item alheio
- **WHEN** uma conta tenta alterar um item cujo proprietário é outra conta
- **THEN** o servidor recusa a operação sem modificar o item existente

### Requirement: Itens mantêm dados operacionais e publicação
O sistema SHALL conservar nos itens de catálogo seus dados operacionais,
imagem quando aplicável, identidade de sincronização, versão, data de
atualização e estado de publicação.

#### Scenario: Item é restaurado após sincronização
- **WHEN** o item sincronizado é consultado em outro dispositivo do mesmo dono
- **THEN** o sistema apresenta os dados operacionais e a situação de publicação confirmados pelo servidor

#### Scenario: Imagem é criada offline
- **WHEN** uma artesã confirma uma peça com imagem sem rede
- **THEN** a imagem continua vinculada à peça local e é enviada com o item quando a sincronização puder ser concluída

### Requirement: Publicação exige prestador verificado
O sistema SHALL tornar um item elegível para o catálogo público somente quando
ele estiver marcado como publicado e a conta proprietária estiver verificada.
Itens pendentes permanecem visíveis apenas ao seu proprietário.

#### Scenario: Prestador pendente cadastra item
- **WHEN** uma conta ainda não verificada cria ou sincroniza um item
- **THEN** o item aparece no catálogo próprio com estado pendente e não aparece no catálogo público

#### Scenario: Item de prestador verificado é publicado
- **WHEN** um item publicado pertence a um prestador verificado
- **THEN** ele se torna elegível para a projeção pública de experiências

### Requirement: Confirmação remota não duplica catálogo
O sistema SHALL reconhecer a confirmação remota de uma criação ou alteração
pendente como a versão do mesmo item, mesmo que a operação seja reenviada após
uma falha de comunicação.

#### Scenario: Criação reenviada
- **WHEN** uma criação local é enviada novamente após uma resposta incerta
- **THEN** o catálogo próprio contém uma única versão do item associado à confirmação do servidor
