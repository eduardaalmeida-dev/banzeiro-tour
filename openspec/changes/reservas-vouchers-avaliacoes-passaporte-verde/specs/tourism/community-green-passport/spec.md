# Spec Delta

## Purpose

Operar o Passaporte Verde Comunitário com missões culturais e ambientais, evidência contextual, selos únicos e progresso persistido por turista. Esta capacidade atende RF09 sem limitar o engajamento a consumo ou recompensas.

## ADDED Requirements

### Requirement: Catálogo pequeno e critérios explícitos
O sistema SHALL oferecer catálogo inicial de quatro missões com código estável, versão, descrição, objetivo, critério de conclusão, comprovação e selo. SHALL preservar os eixos de história, conhecimentos comunitários, ambiente e serviços locais. Os nomes e níveis desta entrega SHALL ser documentados como propostas, sem atribuí-los como decisões do artigo.

#### Scenario: Turista consulta uma missão
- **WHEN** abre seus detalhes
- **THEN** encontra o objetivo, atividade exigida, forma de prova e quem pode confirmar, sem prometer selo só por abrir a página

### Requirement: Missão Memórias do Lugar
O sistema SHALL oferecer `memorias-do-lugar` para valorizar a história local compartilhável. Conclusão SHALL exigir reserva de passeio/trilha realizada e conversa sobre história com relato breve, atestada pelo guia ou barqueiro responsável. Somente realização ou localização SHALL não bastar.

#### Scenario: Guia confirma conversa contextual
- **WHEN** o titular de vivência concluída envia relato e seu guia atesta a conversa
- **THEN** recebe o selo Memórias uma vez, com referência à missão e à participação

#### Scenario: Só existe realização do passeio
- **WHEN** um passeio é concluído sem evidência e confirmação da conversa histórica
- **THEN** a missão Memórias permanece não concluída

### Requirement: Missão Saberes Compartilhados
O sistema SHALL oferecer `saberes-compartilhados` para conhecer técnica/material de artesanato ou preparo tradicional com consentimento. SHALL exigir relato e atestado da artesã ou cozinheira dona da oferta contextual. Compra SHALL não ser exigida e estoque de artesanato SHALL não virar reserva como prova.

#### Scenario: Encontro educativo sem compra
- **WHEN** o turista aprende sobre técnica de uma oferta de artesanato publicada, relata e recebe atestado da dona da oferta
- **THEN** recebe o selo Saberes sem compra, pagamento ou reserva de produto

#### Scenario: Prestador não pertence à oferta
- **WHEN** outra artesã ou cozinheira tenta confirmar o encontro
- **THEN** o atestado é negado, mesmo que ela tenha o mesmo papel ou comunidade

### Requirement: Missão Cuidado com o Território
O sistema SHALL oferecer `cuidado-com-o-territorio` para orientação e ação ambiental segura combinada com o prestador, após passeio/trilha realizado. SHALL exigir relato contextual e atestado do guia/barqueiro sobre a atividade, sem prova automática por GPS ou somente por término da reserva.

#### Scenario: Atividade ambiental acompanhada
- **WHEN** o responsável atesta orientação de descarte e cuidado com resíduos próprios na participação concluída
- **THEN** concede o selo Cuidado uma vez ao titular do claim válido

#### Scenario: Coordenada simulada ou foto isolada
- **WHEN** uma tentativa apresenta somente coordenadas fixas, localização declarada ou imagem sem atestado contextual
- **THEN** não conclui a missão nem cria selo

### Requirement: Missão Encontro com Serviços Locais
O sistema SHALL oferecer `encontro-com-servicos-locais` para reconhecer vivência com trabalho comunitário. SHALL conceder automaticamente o selo Encontro na primeira realização de reserva de barco, trilha ou refeição aceita pelo servidor, utilizando evento único confiável, sem depender de gasto ou pagamento.

#### Scenario: Realização autoritativa chega
- **WHEN** o servidor registra a primeira participação concluída elegível do turista
- **THEN** concede um selo Encontro e atualiza o progresso, mesmo se o processamento precisar ser retomado após falha

#### Scenario: Pedido, QR ou compra sem realização
- **WHEN** existe somente solicitação, confirmação, check-in, abertura de tela ou informação de compra
- **THEN** a missão automática não é concluída

### Requirement: Comprovação manual tem fluxo e responsável
O sistema SHALL aceitar claim próprio do turista com missão/versão, contexto e relato de 1 a 1000 caracteres. SHALL derivar o responsável da oferta e exigir reserva concluída nas missões que a requerem. Claim SHALL seguir `submitted → approved/rejected`, com motivo na rejeição e decisões finais versionadas.

#### Scenario: Contexto não satisfaz a missão
- **WHEN** o turista usa reserva cancelada em missão de história ou oferta alheia ao tipo permitido
- **THEN** o claim é recusado sem atribuir validador arbitrário

#### Scenario: Rejeição fundamentada
- **WHEN** o responsável rejeita claim com motivo
- **THEN** o turista recebe a decisão, não recebe selo e pode submeter nova tentativa com nova identidade e evidência revisada

### Requirement: Validação manual não concede autoridade global
O sistema SHALL restringir confirmação ao responsável do contexto e aos papéis permitidos pela missão. SHALL impedir autoatestado, aprovação por titular ou terceiros e concessão livre a pessoa escolhida por e-mail/nome. Claims privados SHALL estar disponíveis apenas ao titular e ao seu responsável.

#### Scenario: Guia usa Liberar Selo
- **WHEN** o guia aciona “Liberar Selo no Passaporte Verde”
- **THEN** encontra apenas claims aguardando validação de seus próprios contextos permitidos, com objetivo e evidência para decidir

#### Scenario: Outro guia conhece identificador
- **WHEN** outro guia tenta aprovar, rejeitar ou consultar o claim
- **THEN** o sistema nega acesso sem revelar evidência do turista

### Requirement: Selos e progresso são idempotentes
O sistema SHALL conceder no máximo um selo por turista/missão, independente de contexto, quantidade de participantes, eventos, UUIDs ou aparelhos. SHALL permitir somente um claim pendente por turista/missão/contexto. Aprovação, concessão e atualização de progresso SHALL ser consistentes e recuperáveis.

#### Scenario: Aprovações simultâneas
- **WHEN** duas evidências da mesma missão são aprovadas concorrentemente para o mesmo turista
- **THEN** existe um único grant e o progresso aumenta somente uma vez

#### Scenario: Evento automático é reprocessado
- **WHEN** o evento de conclusão é entregue novamente após falha ou reinício
- **THEN** a concessão permanece única e a quantidade de selos não aumenta

### Requirement: Progressão cultural persiste por turista
O sistema SHALL persistir grants com origem, versão da missão, responsável e data. Na versão inicial SHALL usar quantidade de missões distintas: zero indica Início, uma ou duas Aprendiz, três ou quatro Parceiro. SHALL preservar conquistas de missões posteriormente inativadas e não atribuir pontos por gasto ou ranking.

#### Scenario: Diversidade de atividades
- **WHEN** o turista conclui somente a missão automática de serviço
- **THEN** alcança Aprendiz e precisa de outras missões culturais/ambientais para alcançar Parceiro

#### Scenario: Outro aparelho da mesma conta
- **WHEN** o titular sincroniza em uma instalação diferente
- **THEN** recupera os mesmos selos e nível confirmados, sem reiniciar ou duplicar o progresso

#### Scenario: Missão muda ou é inativada
- **WHEN** o catálogo recebe novo texto ou inativa uma missão já conquistada
- **THEN** a conquista e sua versão permanecem no histórico e na progressão v1, sem aceitar novos claims da missão inativa

### Requirement: Passaporte e perfil exibem dados reais
O sistema SHALL ativar página e atalhos de Passaporte com missões, objetivos, progresso, selos concedidos e pendências identificadas. O indicador de Selos no perfil SHALL contar grants distintos recebidos e preservar o indicador existente de experiências disponíveis no catálogo.

#### Scenario: Passaporte foi sincronizado vazio
- **WHEN** o titular não tem grants e recebeu dados válidos
- **THEN** vê zero selos e nível Início, sem números demonstrativos

#### Scenario: Dados ainda não foram recebidos
- **WHEN** não existe Passaporte sincronizado válido
- **THEN** a tela informa carregamento/indisponibilidade e não interpreta ausência de dados como zero confirmado

#### Scenario: Atestado preparado offline
- **WHEN** um guia registra sua decisão sem conexão
- **THEN** vê “Atestado pendente de envio” e nenhum selo ou novo nível definitivo é concedido até aceite do servidor

### Requirement: Consulta offline e navegação preservada
O sistema SHALL manter catálogo de missões e progresso recebido consultáveis offline após reinício na conta titular, com data de sincronização. SHALL preservar localidade, busca, categoria e posição de Explorar ao alternar abas e permitir leitura/ações com fonte ampliada.

#### Scenario: Reinício sem rede
- **WHEN** a conta reabre Passaporte com dados já sincronizados
- **THEN** consegue consultar conquistas e critérios salvos com aviso de desatualização e sem dados de outra conta
