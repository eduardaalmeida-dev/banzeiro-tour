# Design

## Context

O estado `verified` pertence a `provider_profiles` e hoje inicia como falso no esquema, no modelo e no fluxo de cadastro. A projeção pública consulta somente itens publicados cujos prestadores estão homologados. Veja `proposal.md` para a motivação e `specs/identity/automatic-provider-verification/spec.md` para o comportamento esperado.

## Goals / Non-Goals

**Goals:**

- Tornar a homologação automática para todos os tipos de prestador no cadastro.
- Atualizar de forma segura todos os perfis de prestador que já existem no banco.
- Preservar a proteção da vitrine pública contra itens não publicados.
- Garantir que a resposta de cadastro e o perfil sincronizado indiquem homologação ativa.

**Non-Goals:**

- Não adicionar fluxo, tela ou permissões de aprovação manual.
- Não criar uma propriedade de homologação para turistas.
- Não publicar itens que estejam em rascunho, falhos ou ainda não sincronizados.

## Decisions

### Manter `verified` como o indicador de homologação

O indicador atual continuará sendo usado pela vitrine pública. O cadastro definirá `verified` explicitamente como verdadeiro, e o valor padrão do modelo e da coluna será ajustado para verdadeiro. Isso protege tanto o fluxo de cadastro quanto criações futuras por outros caminhos internos.

Alternativa considerada: remover o filtro de `verified` da vitrine. Foi descartada porque eliminaria uma proteção existente e alteraria a elegibilidade de dados manualmente marcados como não homologados.

### Migrar dados com atualização somente para verdadeiro

Uma nova migração atualizará todos os registros de `provider_profiles` para `verified = true` e ajustará o padrão da coluna. A operação é segura em reexecuções porque a atribuição do mesmo valor não muda os demais campos.

No rollback, somente o padrão da coluna volta ao valor anterior. Os registros já homologados não serão revertidos para pendentes, pois isso destruiria o estado de negócio promovido pela atualização.

### Preservar a separação de turistas

Turistas continuam usando somente `tourist_profiles`; não há coluna ou requisito de homologação para eles. A interpretação de “todos os usuários” neste ambiente é todos os usuários que possuem perfil de prestador e podem publicar catálogo.

### Restringir a sincronização privada ao perfil autenticado

O coordenador de sincronização selecionará o catálogo próprio de acordo com o tipo de perfil: barqueiro consulta saídas, guia consulta trilhas, artesã consulta artesanatos e cozinheira consulta refeições. Turistas não consultam catálogo privado. Depois dessa etapa, todos os perfis atualizam a vitrine pública.

Alternativa considerada: ignorar respostas de autorização ao consultar todos os catálogos. Foi descartada porque mascararia permissões incorretas e manteria requisições desnecessárias; selecionar previamente o recurso permitido respeita as políticas da API.

## Risks / Trade-offs

- [Homologação automática reduz a revisão humana] → O ambiente assume confiança no cadastro; uma futura necessidade de revisão manual exigirá uma regra de negócio própria.
- [Migração altera todos os prestadores pendentes] → A migração atua somente no indicador de homologação e preserva dados profissionais e turísticos.
- [Clientes mantêm perfil antigo em cache] → A próxima sincronização do perfil atualiza o estado local; o usuário pode usar a ação de atualizar ou reiniciar a sessão durante o teste.
- [Uma consulta privada negada interrompe a vitrine] → O coordenador não consulta catálogos sem permissão e sempre alcança a etapa de atualização pública para a sessão elegível.

## Migration Plan

1. Criar a migração para ajustar o padrão da coluna e homologar os perfis existentes.
2. Atualizar o modelo, a factory e o controlador de cadastro para que novos prestadores recebam `verified = true` de forma explícita.
3. Atualizar o sincronizador para consultar somente o catálogo autorizado pelo perfil e atualizar testes de cadastro, relações de perfil e vitrine pública.
4. Executar as migrações no banco local, sincronizar o guia e atualizar a tela turística para validar que a experiência publicada é recebida.
