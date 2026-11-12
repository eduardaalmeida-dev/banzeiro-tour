# Spec Delta

## Purpose

Define garantias de dados offline-first reutilizáveis para que recursos do
produto funcionem sem rede e sincronizem com segurança ao reconectar.

## ADDED Requirements

### Requirement: Escrita local imediata
O sistema SHALL gravar toda criação, alteração ou remoção adotada por um
domínio offline-first no armazenamento local antes de tentar comunicação
remota, e SHALL refletir a alteração imediatamente na interface.

#### Scenario: Criação sem conexão
- **WHEN** uma pessoa confirma um dado válido enquanto o dispositivo está sem rede
- **THEN** o item aparece imediatamente na área local apropriada e fica identificado como pendente de sincronização

#### Scenario: Leitura de dados em cache
- **WHEN** a rede está indisponível e há uma cópia local de um domínio
- **THEN** o sistema apresenta a cópia local sem bloquear a experiência por uma requisição remota

### Requirement: Fila persistente de operações
O sistema SHALL manter uma fila persistente para operações remotas pendentes,
com identidade única da operação, tipo de alteração, recurso afetado, conta
proprietária, estado, tentativa, data e erro compreensível quando houver.

#### Scenario: Reinicialização com operação pendente
- **WHEN** o aplicativo é fechado antes de enviar uma alteração local
- **THEN** a operação permanece disponível para sincronização após a reabertura

#### Scenario: Operação falha remotamente
- **WHEN** o servidor rejeita ou não conclui uma operação pendente
- **THEN** o dado local é preservado, a operação fica marcada como falha e o usuário pode entender que ela não foi publicada

### Requirement: Sincronização idempotente e retomável
O sistema SHALL reenviar operações pendentes quando for possível sincronizar,
sem criar duplicatas mesmo se a mesma operação for enviada mais de uma vez,
e SHALL permitir uma nova tentativa após falha transitória.

#### Scenario: Reenvio após interrupção de rede
- **WHEN** uma tentativa é interrompida após o servidor já aceitar a operação
- **THEN** o reenvio não cria outro recurso e o item local passa a refletir a confirmação remota

#### Scenario: Nova tentativa manual
- **WHEN** uma operação permanece com falha após a conectividade retornar
- **THEN** a pessoa pode acionar uma nova tentativa sem refazer o cadastro

### Requirement: Reconciliação incremental do servidor
O sistema SHALL obter alterações remotas desde a última sincronização bem
sucedida e SHALL atualizar o cache local com versões mais recentes que não
tenham conflito com alterações locais pendentes.

#### Scenario: Outro dispositivo publica conteúdo
- **WHEN** uma conta publica ou atualiza um recurso em outro dispositivo
- **THEN** o dispositivo atual recebe a alteração na próxima atualização incremental aplicável

#### Scenario: Cache público é atualizado
- **WHEN** uma atualização remota do catálogo público é recebida
- **THEN** a vitrine offline passa a usar a versão mais recente recebida sem exigir uma nova instalação

### Requirement: Conflitos são explícitos
O sistema SHALL detectar uma alteração concorrente incompatível por versão ou
data de atualização e SHALL impedir que uma versão local pendente substitua
silenciosamente a versão remota.

#### Scenario: Edição concorrente do mesmo recurso
- **WHEN** uma alteração local é enviada contra uma versão remota mais nova
- **THEN** o sistema marca o item como conflituoso, conserva ambas as referências necessárias e apresenta uma ação de resolução definida pelo produto

### Requirement: Isolamento de dados por conta
O sistema SHALL separar no armazenamento local os dados privados e operações
pendentes de cada conta, e SHALL manter registros legados sem proprietário fora
da sincronização até uma associação explícita.

#### Scenario: Troca de conta no mesmo dispositivo
- **WHEN** uma conta diferente passa a usar o aplicativo
- **THEN** ela não visualiza nem envia operações privadas pendentes da conta anterior

#### Scenario: Registro local legado sem dono
- **WHEN** o sistema encontra um registro de catálogo criado antes de existir autoria
- **THEN** ele não é associado automaticamente a nenhuma conta nem publicado no catálogo público
