# Spec Delta

## Purpose

Manter os novos dados turísticos disponíveis localmente e reconciliar operações suportadas com o servidor sem perda, duplicação ou vazamento entre contas. Esta capacidade aplica RF06, RF08 e RNF03 ao novo fluxo.

## ADDED Requirements

### Requirement: Leitura local preserva fatos recebidos
O sistema SHALL persistir reservas, vouchers, realizações, avaliações, missões e progresso recebidos para consulta local, com versão e data de sincronização. Dados privados SHALL exigir a conta autorizada; consulta pública SHALL conter somente projeções públicas.

#### Scenario: Consulta após reinício offline
- **WHEN** o titular reinicia sem rede após receber voucher e progresso
- **THEN** consegue consultá-los na conta autorizada com estado conhecido e aviso de desatualização, sem depender de chamada remota para renderizar

#### Scenario: Primeira carga não existe
- **WHEN** não há cópia recebida de um domínio
- **THEN** o aplicativo informa ausência de dados salvos, sem usar demonstrações ou zero como confirmação remota

### Requirement: Operações offline suportadas são explícitas
O sistema SHALL permitir preparar offline solicitações/cancelamentos de reserva, avaliações elegíveis, claims, atestados de missão e conclusão de participação iniciada, gravando intenção antes de envio. SHALL exigir conexão para gerir sessões, confirmar/recusar reservas e validar/consumir vouchers.

#### Scenario: Solicitar sessão já conhecida offline
- **WHEN** o turista solicita reserva de sessão previamente recebida sem conexão
- **THEN** a intenção aparece pendente, com identidade e quantidades preservadas, sem promessa de disponibilidade ou voucher

#### Scenario: Prestador confirma offline
- **WHEN** o prestador tenta confirmar reserva sem rede
- **THEN** recebe indicação de necessidade de conexão e nenhuma confirmação de negócio é criada localmente

### Requirement: Pendência não equivale a efeito de negócio
O sistema SHALL separar estado canônico de negócio e intenção pendente/falha/conflito. Cancelamento local SHALL não liberar disponibilidade; atestado local SHALL não gerar realização elegível ou selo; avaliação local SHALL não mudar reputação pública até aceite do servidor.

#### Scenario: Cancelamento pendente encontra prazo vencido
- **WHEN** pedido preparado antes do início só chega ao servidor após o limite permitido
- **THEN** o servidor recusa, a interface preserva a decisão canônica e explica o conflito sem simular vaga devolvida

#### Scenario: Atestado de conclusão aguarda envio
- **WHEN** o responsável prepara conclusão offline
- **THEN** o turista não pode avaliar nem recebe missão automática por esse rascunho, até a realização ser aceita

### Requirement: Comandos persistem e recuperam interrupções
O sistema SHALL guardar identidade estável, conta, recurso, ação, payload, versão esperada, dependências, tentativas e erro das operações. SHALL recuperar gravação local interrompida e envio em andamento após reinício, sem perder intenção nem refazer efeito já aceito.

#### Scenario: Falha entre dado local e fila
- **WHEN** o aplicativo encerra durante a persistência de uma intenção
- **THEN** recupera registro e comando consistentemente antes de enviar, sem reserva órfã ou operação ausente

#### Scenario: Falha depois de resposta antes de remover comando
- **WHEN** o canônico é persistido e o app cai antes de concluir a fila
- **THEN** retoma com a mesma identidade e o servidor não repete o efeito

### Requirement: Reenvio idempotente inclui todos os efeitos
O sistema SHALL identificar cada mutação pela conta e UUID da operação, verificando também o payload. Repetição autorizada idêntica SHALL recuperar o resultado original; mesma chave com conteúdo diferente SHALL gerar conflito. Unicidade de reserva, voucher, avaliação, realização e selo SHALL valer mesmo com novas chaves.

#### Scenario: Timeout após commit
- **WHEN** a conexão cai após confirmar reserva, consumir voucher, concluir participação ou aprovar missão no servidor
- **THEN** o reenvio da tentativa original recupera o resultado sem outro voucher, consumo, evento ou selo

#### Scenario: Chave é reutilizada para outra quantidade
- **WHEN** uma operação aceita é reenviada com mesma chave e payload alterado
- **THEN** retorna conflito de idempotência sem alterar a reserva existente

### Requirement: Dependências e conflitos são respeitados
O sistema SHALL enviar comandos em ordem por conta/recurso e dependências, sem compactar transições em atualização genérica. SHALL usar versão para alterações concorrentes, conservar intenção e canônico em conflito e exigir revisão para novo comando incompatível.

#### Scenario: Solicitar e depois cancelar sem rede
- **WHEN** existem criação e cancelamento dependente na fila
- **THEN** o cancelamento só referencia a reserva reconciliada e o resultado final não é substituído por uma confirmação local presumida

#### Scenario: Outro aparelho altera estado
- **WHEN** uma operação usa versão remota anterior
- **THEN** a interface apresenta estado atual e intenção rejeitada para revisar ou desistir, sem sobrescrita automática

### Requirement: Erros permanentes não ficam em repetição infinita
O sistema SHALL repetir timeout e falhas transitórias com backoff e permitir tentativa manual. SHALL suspender acesso privado em 401 e distinguir falha de autorização, validação ou conflito de negócio, preservando dados para revisão sem reenviar continuamente o mesmo comando inválido.

#### Scenario: Sem vagas na reconciliação
- **WHEN** o servidor rejeita pedido offline por capacidade
- **THEN** a intenção fica com falha compreensível e pode ser revisada para outro pedido, sem repetir como se falta de vaga fosse falha de rede

#### Scenario: Autenticação expirou
- **WHEN** o servidor retorna 401
- **THEN** operações ficam preservadas para a mesma conta e nenhum token de outra conta é utilizado para enviá-las

### Requirement: Reconciliação incremental é retomável
O sistema SHALL disponibilizar alterações privadas autorizadas com cursor estável, versões e estados finais/tombstones. SHALL avançar cursor só após salvar página completa e não sobrepor canônico recente por resposta antiga nem apagar intenção pendente ao receber pull.

#### Scenario: Página falha parcialmente
- **WHEN** ocorre interrupção antes de persistir toda a página
- **THEN** o cursor não avança e o reprocessamento não duplica recursos

#### Scenario: Avaliação excluída em outro aparelho
- **WHEN** chega sua exclusão remota
- **THEN** ela sai da projeção pública salva e não reaparece por resposta de versão anterior

#### Scenario: Confirmação aparece em outro dispositivo
- **WHEN** o prestador confirma uma reserva e o turista sincroniza em instalação distinta
- **THEN** recebe reserva e voucher canônicos, mesmo sem ter recebido a resposta original do comando

### Requirement: Troca de conta isola envio e leitura
O sistema SHALL particionar dados privados, operações e cursores por conta e impedir leitura/envio de conta anterior após logout. Respostas iniciadas na sessão antiga SHALL não reativar navegação ou persistir dados na partição nova. Operações antigas SHALL ser preservadas para seu dono.

#### Scenario: Logout durante requisição
- **WHEN** uma requisição começa na conta A, ocorre saída e entrada na B antes da resposta
- **THEN** a resposta não atualiza a interface ou dados privados de B e não dispara continuação da fila de A sob credencial de B

#### Scenario: Conta original retorna
- **WHEN** A volta ao mesmo aparelho
- **THEN** pode reconciliar suas pendências originais sem acessar nem sobrescrever as de B

#### Scenario: Consulta pública após saída
- **WHEN** alguém consulta catálogo salvo após logout
- **THEN** pode ver projeção pública e capas, mas não vouchers, reservas, claims ou progresso privado anteriores

### Requirement: Evolução conserva dados e comandos existentes
O sistema SHALL adicionar os novos domínios sem apagar ofertas, imagens, localidades, contas ou operações de catálogo/mídia existentes. Tipos e versões de operação desconhecidos SHALL ser preservados como não suportados, sem execução por fallback em outro domínio.

#### Scenario: Atualização com trabalho pendente
- **WHEN** a versão nova abre uma base com catálogo, capas, localidades e envios anteriores pendentes
- **THEN** mantém identidades e bytes e permite continuar a sincronização anterior junto das novas operações

#### Scenario: Comando desconhecido
- **WHEN** encontra operação de tipo ou versão não compreendida
- **THEN** informa a incompatibilidade e conserva o registro, sem enviá-lo como catálogo de barco ou mídia

### Requirement: Ciclo de sincronização não depende de rede contínua
O sistema SHALL tentar reconciliação ao iniciar, retomar, receber indicação de conectividade e por tentativa manual, usando sucesso HTTP como confirmação. SHALL não prometer execução contínua em segundo plano nem transformar indicação de rede em confirmação de reserva.

#### Scenario: Rede aparente sem API alcançável
- **WHEN** o dispositivo indica conexão mas a API não responde
- **THEN** dados salvos continuam consultáveis e comandos permanecem pendentes/falhos recuperáveis sem confirmação fictícia
