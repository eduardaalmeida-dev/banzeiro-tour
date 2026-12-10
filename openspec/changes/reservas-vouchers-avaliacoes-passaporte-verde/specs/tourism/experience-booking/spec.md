# Spec Delta

## Purpose

Permitir que turistas solicitem experiências com agenda real e recebam decisão do prestador, preservando capacidade e diferenças entre categorias. Esta capacidade atende RF03.

## ADDED Requirements

### Requirement: Agendamento começa na oferta selecionada
O sistema SHALL integrar “Agendar Experiência Direta” ao fluxo da identidade pública selecionada, exigindo conta turista para solicitar. SHALL preservar detalhes, imagens, localidade e contexto de navegação existentes.

#### Scenario: Turista abre a agenda do detalhe
- **WHEN** um turista autenticado aciona o botão em uma oferta agendável
- **THEN** vê sessões dessa oferta e seu prestador, sem trocar a oferta por outra de mesmo título

#### Scenario: Visitante usa catálogo salvo
- **WHEN** um visitante sem sessão privada tenta solicitar
- **THEN** o sistema exige autenticação pelo fluxo existente e mantém a consulta pública disponível sem liberar dados privados

#### Scenario: Retorno ao catálogo
- **WHEN** o turista retorna do agendamento ao detalhe e a Explorar
- **THEN** busca, localidade, categoria, resultados e posição anteriores permanecem preservados

### Requirement: Categorias têm unidades próprias
O sistema SHALL agendar barcos por assentos/participantes, trilhas por pessoas e refeições por porções, com participantes informados separadamente. Artesanato SHALL continuar sendo produto sem reserva nesta entrega.

#### Scenario: Grupo reserva refeição
- **WHEN** o titular solicita uma refeição para três participantes e quatro porções
- **THEN** quatro porções são exigidas da quota da sessão, sem criar quatro passageiros nem presumir mesas disponíveis

#### Scenario: Peça de artesanato
- **WHEN** o turista abre artesanato e sua ação de agendamento
- **THEN** recebe explicação de que a categoria não suporta reserva nesta entrega, sem criar sessão, pedido de compra ou reduzir estoque

### Requirement: Agenda explícita por responsável
O sistema SHALL permitir ao dono criar e gerir online sessões com data, início, fim, fuso e capacidade dentro do limite da oferta. SHALL rejeitar intervalos inválidos e sobreposição de sessões de barco ou trilha do mesmo prestador. Sessões de refeições SHALL ter quota própria por oferta/janela.

#### Scenario: Oferta antiga não tem agenda
- **WHEN** uma oferta legada sem sessão é consultada
- **THEN** permanece legível com aviso de agenda não disponibilizada, sem transformar horário textual em uma data de reserva

#### Scenario: Prestador abre duas agendas incompatíveis
- **WHEN** um guia tenta abrir sessão sobreposta a outra de sua responsabilidade em oferta diferente
- **THEN** a segunda abertura é rejeitada mesmo se ambas forem solicitadas concorrentemente

#### Scenario: Datas no aparelho usam outro fuso
- **WHEN** a sessão é consultada em aparelho fora do Amazonas
- **THEN** data e hora exibidas identificam o fuso America/Manaus da experiência

### Requirement: Alteração de sessão preserva compromissos
O sistema SHALL tornar oferta, unidade e datas da sessão imutáveis após receber reserva. SHALL permitir fechar novas solicitações e ajustar capacidade versionada sem ficar abaixo das alocações. Mudança no limite da oferta SHALL bloquear novas alocações acima do menor limite vigente sem cancelar reservas existentes.

#### Scenario: Dono fecha sessão confirmada
- **WHEN** o responsável fecha uma sessão com reserva confirmada
- **THEN** novas solicitações são bloqueadas e a reserva/voucher existente permanece válido pelas regras de uso

#### Scenario: Limite da oferta cai
- **WHEN** o limite do catálogo passa a ser menor que a quantidade já alocada na sessão
- **THEN** reservas existentes são preservadas e novas alocações são bloqueadas até regularização

### Requirement: Identidades e quantidades são verificadas
O sistema SHALL vincular cada reserva ao turista autenticado, sessão, oferta e prestador derivados no servidor. Quantidades SHALL ser inteiras positivas e respeitar a categoria. SHALL permitir somente uma participação ativa do titular na mesma sessão, contando também concluída e ausência.

#### Scenario: Cliente tenta escolher outro prestador
- **WHEN** uma solicitação envia oferta e sessão incompatíveis ou tenta impor o dono ou turista
- **THEN** a operação é rejeitada sem criar reserva ou consumir capacidade

#### Scenario: Duplo toque com outra operação
- **WHEN** o mesmo titular solicita duas reservas ativas para a mesma sessão com UUIDs diferentes
- **THEN** somente uma participação é criada e a segunda recebe conflito de duplicidade

#### Scenario: Nova tentativa após cancelamento
- **WHEN** uma reserva foi cancelada e o titular solicita novamente antes do início com nova identidade
- **THEN** o servidor verifica a disponibilidade atual e pode aceitar nova reserva, sem reabrir a cancelada

### Requirement: Capacidade autoritativa sem excesso
O sistema SHALL verificar e alocar capacidade atomicamente no servidor, incluindo retenções válidas e reservas confirmadas, iniciadas, concluídas e ausências da sessão. SHALL rejeitar excesso e não usar estoque, contadores manuais ou cache como fonte autoritativa.

#### Scenario: Última vaga disputada
- **WHEN** dois turistas solicitam simultaneamente a última unidade disponível
- **THEN** somente um pedido é aceito, o outro recebe indisponibilidade e a soma alocada não ultrapassa o limite

#### Scenario: Catálogo mostra capacidade antiga
- **WHEN** a disponibilidade em cache é maior que a atual ao enviar a solicitação
- **THEN** prevalece a capacidade do servidor e nenhuma reserva é mostrada como confirmada por causa do cache

### Requirement: Solicitação retém capacidade por prazo finito
O sistema SHALL criar solicitação aceita como `requested`, retendo unidades até o menor instante entre criação mais 24 horas e início da sessão. SHALL expirar retenções vencidas nas decisões de disponibilidade, mesmo sem rotina periódica executada, usando relógio do servidor.

#### Scenario: Retenção vence sem confirmação
- **WHEN** o prazo é atingido e outro pedido consulta ou disputa capacidade
- **THEN** a reserva anterior passa a `expired`, libera sua retenção uma vez e não recebe voucher

#### Scenario: Solicitação chega tarde
- **WHEN** um pedido feito offline chega ao servidor no início da sessão ou depois
- **THEN** é rejeitado sem retenção, voucher ou confirmação retroativa

### Requirement: Confirmação e recusa pelo responsável
O sistema SHALL permitir somente ao dono confirmar ou recusar `requested` válida antes de vencer. Confirmar SHALL produzir `confirmed` e voucher em um único resultado atômico, sem pagamento; recusar SHALL produzir `rejected` e liberar retenção. Estados finais SHALL não ser reabertos.

#### Scenario: Responsável confirma pedido
- **WHEN** o dono confirma solicitação válida
- **THEN** a reserva fica confirmada com um voucher, mantendo a mesma alocação sem cobrar ou exigir transação financeira

#### Scenario: Confirmação disputa expiração
- **WHEN** uma confirmação chega quando o prazo já venceu
- **THEN** a reserva expira, não recebe voucher e a resposta informa o estado canônico

#### Scenario: Prestador alheio tenta decidir
- **WHEN** outro prestador tenta confirmar ou recusar uma reserva
- **THEN** a ação é negada sem revelar documento privado nem modificar a disponibilidade

### Requirement: Cancelamento libera uma única vez
O sistema SHALL permitir ao titular cancelar `requested` ainda válida e ao titular ou dono cancelar `confirmed` antes do início e sem voucher usado. Cancelamento do dono SHALL exigir motivo. SHALL revogar voucher e liberar unidades atomicamente, sem permitir cancelamento após início ou realização.

#### Scenario: Confirmação é cancelada
- **WHEN** o titular cancela uma confirmada antes do início
- **THEN** a reserva fica `cancelled`, seu voucher fica revogado e a capacidade retorna uma única vez, inclusive após reenvio

#### Scenario: Cancelamento após início
- **WHEN** um cancelamento chega ao servidor no início ou depois, ainda que tenha sido preparado offline antes
- **THEN** é recusado, mantendo estado autoritativo e informando o conflito ao titular

### Requirement: Estados de atendimento são explícitos
O sistema SHALL distinguir `confirmed`, `in_progress`, `completed` e `no_show`. Consumo válido do voucher inicia atendimento; atestado posterior de realização conclui. Sem consumo até fim mais duas horas, SHALL marcar ausência e expirar voucher, sem elegibilidade para avaliações.

#### Scenario: Horário termina sem uso
- **WHEN** passa a janela de consumo sem check-in
- **THEN** a reserva vira `no_show`, mantém alocação histórica e não é tratada como realizada

#### Scenario: Atendimento começou sem atestado
- **WHEN** o voucher foi consumido mas o responsável ainda não confirmou realização
- **THEN** a reserva permanece `in_progress`, mesmo após o fim, sem conclusão automática pelo relógio

### Requirement: Consulta privada informa fatos e pendências
O sistema SHALL listar reservas próprias do turista e atendimentos do dono com estados, quantidades, sessão e informação mínima do titular. SHALL separar pendência de envio, solicitação recebida e confirmação, com ações acessíveis em telas pequenas e texto ampliado.

#### Scenario: Pedido sem reconciliação
- **WHEN** uma intenção local ainda não foi aceita remotamente
- **THEN** aparece “Pendente de envio” sem confirmar vaga ou produzir voucher

#### Scenario: Outro turista consulta histórico
- **WHEN** uma conta tenta ler reserva de outra
- **THEN** não recebe seu conteúdo privado, mesmo conhecendo o identificador
