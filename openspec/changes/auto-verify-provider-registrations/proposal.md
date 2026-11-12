# Proposal

## Why

O fluxo atual cria perfis de prestador com homologação pendente, impedindo que itens publicados apareçam na vitrine turística até uma intervenção manual. Neste ambiente, todo prestador cadastrado deve estar homologado imediatamente e os perfis existentes devem seguir a mesma regra.

## What Changes

- Cadastrar perfis de prestador (`barqueiro`, `guia`, `artesa` e `cozinheira`) já homologados.
- Marcar como homologados todos os perfis de prestador existentes por meio de uma migração de dados segura para execuções repetidas.
- Retornar o estado homologado no resultado do cadastro e manter a elegibilidade do catálogo público condicionada ao item estar publicado.
- Atualizar testes de cadastro e da vitrine pública para refletir a homologação automática.

## Capabilities

### New Capabilities

- `identity/automatic-provider-verification`: garante homologação automática de prestadores novos e existentes neste ambiente.

### Modified Capabilities

- Nenhuma.

## Impact

- API Laravel: cadastro, modelo de perfil de prestador e nova migração de dados.
- Banco de dados: `provider_profiles.verified` passa a ser verdadeiro para registros existentes e novos.
- Vitrine turística: itens publicados por qualquer prestador cadastrado tornam-se elegíveis após a sincronização.
- Turistas não sofrem alteração de perfil: não possuem estado de homologação nem publicam catálogo.
