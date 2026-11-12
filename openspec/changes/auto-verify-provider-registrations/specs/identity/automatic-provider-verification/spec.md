# Spec Delta

## Purpose

Garante que prestadores deste ambiente sejam homologados automaticamente, permitindo que seus itens publicados integrem a vitrine turística.

## ADDED Requirements

### Requirement: Prestadores novos são homologados no cadastro
O sistema SHALL criar o perfil de todo prestador cadastrado com estado de homologação ativo e SHALL retornar esse estado na resposta de cadastro. O cadastro de turista SHALL permanecer disponível sem exigir um estado de homologação de prestador.

#### Scenario: Guia realiza cadastro
- **WHEN** uma pessoa conclui o cadastro com o perfil `guia`
- **THEN** seu perfil de prestador é persistido como homologado e a resposta informa `verified` como verdadeiro

#### Scenario: Turista realiza cadastro
- **WHEN** uma pessoa conclui o cadastro com o perfil `turista`
- **THEN** o cadastro é concluído sem criar um perfil de prestador

### Requirement: Prestadores existentes são homologados
O sistema SHALL homologar todos os perfis de prestador já persistidos ao aplicar a atualização de banco de dados, sem alterar os dados profissionais ou os perfis turísticos.

#### Scenario: Perfil pendente existe antes da atualização
- **WHEN** a atualização de banco é aplicada em um perfil de prestador não homologado
- **THEN** o perfil passa a estar homologado e seus demais dados são preservados

### Requirement: Itens publicados de prestadores homologados são elegíveis para a vitrine
O sistema SHALL manter itens publicados de prestadores homologados elegíveis para a projeção pública de experiências após a sincronização.

#### Scenario: Prestador recém-cadastrado publica uma trilha
- **WHEN** um guia homologado automaticamente sincroniza uma trilha marcada como publicada
- **THEN** a trilha é retornada pela vitrine pública para atualização do cache turístico

### Requirement: Atualização turística não depende de catálogos privados
O sistema SHALL buscar a vitrine pública para uma sessão de turista sem consultar catálogos privados de prestador. Para prestadores, o sistema SHALL consultar somente o tipo de catálogo permitido para seu perfil antes de atualizar a vitrine pública.

#### Scenario: Turista atualiza experiências
- **WHEN** um turista solicita a atualização da tela Explorar
- **THEN** as experiências públicas são armazenadas no cache sem uma requisição a catálogo privado de prestador

#### Scenario: Guia atualiza suas trilhas
- **WHEN** um guia sincroniza sua sessão
- **THEN** o sistema consulta somente suas trilhas próprias e atualiza a vitrine pública sem consultar catálogos de outros perfis
