# Spec Delta

## Purpose

Emitir e consultar comprovantes de reservas confirmadas, impedir consumo duplicado e registrar a realização que fundamenta avaliações e missões. Esta capacidade complementa RF03.

## ADDED Requirements

### Requirement: Emissão única vinculada à confirmação
O sistema SHALL emitir exatamente um voucher para cada reserva confirmada, na mesma operação autoritativa da confirmação. Código único imprevisível e QR Code SHALL representar o mesmo documento, sem dados pessoais ou credenciais no conteúdo codificado.

#### Scenario: Confirmação é repetida
- **WHEN** a confirmação aceita é reenviada com a mesma identidade de operação
- **THEN** retorna o mesmo voucher e código sem emitir outro documento ou alterar capacidade novamente

#### Scenario: Falha durante emissão
- **WHEN** não é possível persistir voucher e confirmação juntos
- **THEN** a reserva não fica confirmada sem documento e a tentativa pode ser recuperada sem duplicação

#### Scenario: Pedido ainda não confirmado
- **WHEN** uma reserva está localmente pendente, solicitada, recusada ou expirada
- **THEN** não possui código ou QR de voucher válido

### Requirement: Documento privado consultável pelo titular
O sistema SHALL oferecer Meus Vouchers com código, QR, estado, oferta, prestador, sessão, quantidades e última atualização recebida. Somente titular e responsável pelo atendimento SHALL consultar seu documento privado. Reservas ainda sem voucher SHALL ser identificadas separadamente.

#### Scenario: Titular abre documento salvo
- **WHEN** o turista abre um voucher previamente recebido
- **THEN** vê o mesmo documento ligado à sua reserva, sem dados de outra conta ou valores demonstrativos

#### Scenario: Identificador conhecido por terceiro
- **WHEN** outro turista ou prestador sem vínculo consulta o documento por identificador
- **THEN** o acesso é negado sem revelar código, QR ou identidade do titular

### Requirement: Consulta offline não garante validade atual
O sistema SHALL persistir vouchers recebidos para consulta offline após reinício na conta autorizada. SHALL mostrar data de sincronização e aviso de que o estado salvo pode ter mudado, sem apresentar consulta local como validação ou consumo.

#### Scenario: Revogação ainda não chegou ao aparelho
- **WHEN** um documento salvo é aberto offline após possível cancelamento em outro aparelho
- **THEN** a tela apresenta o estado conhecido com aviso de desatualização e exige validação online pelo responsável

### Requirement: Inspeção e consumo são autorizados
O sistema SHALL permitir inspecionar e consumir código/QR somente ao prestador da reserva, com sessão autenticada e resposta online. Inspeção SHALL não alterar estado. Consumo SHALL exigir voucher `issued` e reserva `confirmed`, a partir do início e antes de fim da sessão mais duas horas, pelo relógio do servidor.

#### Scenario: Responsável confere código
- **WHEN** o dono inspeciona online um código válido
- **THEN** recebe contexto mínimo de atendimento e o voucher continua não consumido

#### Scenario: Código lido por outro guia
- **WHEN** um guia sem vínculo lê QR de experiência de outro prestador
- **THEN** não pode inspecionar dados privados nem consumir o voucher, independentemente de sua homologação

#### Scenario: Consumo fora da janela
- **WHEN** o responsável tenta usar voucher antes do início ou a partir de fim mais duas horas
- **THEN** o consumo é negado com estado autoritativo, sem início retroativo ou antecipado

### Requirement: Consumo único e estados finais
O sistema SHALL transformar atomicamente voucher `issued` em `used` e reserva `confirmed` em `in_progress`. SHALL permitir `issued → revoked` por cancelamento e `issued → expired` por janela vencida. `used`, `revoked` e `expired` SHALL ser finais e não transferíveis nem reativáveis nesta versão.

#### Scenario: Dois aparelhos usam o mesmo voucher
- **WHEN** dois consumos distintos chegam simultaneamente para o mesmo código
- **THEN** somente um inicia atendimento e o outro recebe conflito de uso, sem nova realização ou alocação

#### Scenario: Cancelamento concorre com consumo
- **WHEN** cancelamento permitido e consumo disputam a mesma reserva
- **THEN** um único resultado válido prevalece, sem voucher usado em reserva cancelada ou vaga liberada por atendimento iniciado

#### Scenario: Voucher revogado é reapresentado
- **WHEN** uma cópia do QR revogado ou expirado é apresentada
- **THEN** o sistema recusa uso e mantém o estado final

### Requirement: Sem consumo offline
O sistema SHALL bloquear validação e consumo sem resposta do servidor, mesmo com voucher salvo. SHALL informar a necessidade de conexão e não criar entrada aceita ou consumo pendente local como substituto de validação.

#### Scenario: Responsável está sem rede
- **WHEN** tenta validar ou consumir código offline
- **THEN** vê “Conecte-se para validar; este voucher ainda não foi consumido”, sem marcar entrada ou disponibilizar avaliação/selos

#### Scenario: Resposta do consumo foi perdida
- **WHEN** a rede cai após o servidor consumir o voucher
- **THEN** o cliente conserva a identidade da tentativa e reconcilia online; repetir a mesma operação recupera o resultado original sem consumir novamente

### Requirement: Realização requer atestado separado
O sistema SHALL registrar realização somente pelo dono após o fim da sessão e a partir de `in_progress`. SHALL exigir horário da atividade dentro do intervalo da sessão, registrar autor/data do servidor e produzir uma única conclusão por reserva. Exibir QR ou consumir voucher SHALL não concluir automaticamente a experiência.

#### Scenario: Prestador conclui experiência iniciada
- **WHEN** após o fim o responsável atesta realização com horário válido
- **THEN** a reserva fica `completed`, gera um único evento durável de realização e passa a poder apoiar avaliações e missões cabíveis

#### Scenario: Atestado é reenviado após reinício
- **WHEN** uma conclusão já aceita é reenviada com a mesma identidade
- **THEN** retorna a conclusão anterior sem outro evento ou selo

#### Scenario: Turista tenta autodeclarar realização
- **WHEN** o titular tenta concluir sua própria reserva ou o dono tenta concluir antes do fim ou sem check-in
- **THEN** a operação é negada sem criar elegibilidade

### Requirement: Interface oferece acesso real e acessível
O sistema SHALL substituir os atalhos futuros de vouchers por consulta real e contar no perfil os vouchers `issued` conhecidos, identificando a última sincronização. SHALL distinguir dados ainda não recebidos de lista vazia e oferecer leitura/entrada manual de código além do QR.

#### Scenario: Primeira sincronização ainda não ocorreu
- **WHEN** o perfil não tem dados válidos de vouchers
- **THEN** mostra indisponibilidade ou carregamento, sem converter ausência de integração em zero

#### Scenario: Sincronização válida retorna vazio
- **WHEN** o servidor retorna lista vazia ao titular
- **THEN** a consulta mostra estado vazio e o indicador mostra zero real

#### Scenario: Câmera indisponível e texto ampliado
- **WHEN** o responsável não pode usar câmera ou usa fonte ampliada
- **THEN** consegue inserir código e alcançar ações e estado sem conteúdo sobreposto em tela pequena
