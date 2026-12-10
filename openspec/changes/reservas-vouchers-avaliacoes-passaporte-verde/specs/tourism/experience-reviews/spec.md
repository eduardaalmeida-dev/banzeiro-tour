# Spec Delta

## Purpose

Permitir avaliações comunitárias de serviços efetivamente realizados, com autoria protegida, unicidade por participação e agregados verificáveis. Esta capacidade atende RF05.

## ADDED Requirements

### Requirement: Elegibilidade depende de realização autoritativa
O sistema SHALL permitir nota e comentário somente ao turista titular de reserva `completed` com realização aceita pelo servidor. Oferta e prestador avaliados SHALL ser derivados dessa reserva. Uma reserva de grupo SHALL dar elegibilidade a uma avaliação pelo titular, sem contas fictícias para acompanhantes.

#### Scenario: Titular avalia participação concluída
- **WHEN** o turista envia avaliação de sua reserva realizada
- **THEN** o sistema vincula a avaliação à participação, oferta e prestador corretos

#### Scenario: Voucher não comprova conclusão
- **WHEN** uma conta tenta avaliar reserva apenas confirmada ou iniciada, mesmo exibindo código de voucher
- **THEN** a avaliação é recusada até existir conclusão autoritativa

#### Scenario: Estados inelegíveis
- **WHEN** alguém tenta avaliar reserva cancelada, recusada, expirada, ausente ou com realização apenas pendente de envio
- **THEN** o sistema não publica avaliação nem altera nota agregada

#### Scenario: Autoria ou alvo forjados
- **WHEN** outro turista ou prestador tenta avaliar a participação ou alterar seu alvo
- **THEN** a operação é negada sem expor dados privados ou criar comentário em nome do titular

### Requirement: Nota e comentário têm limites claros
O sistema SHALL aceitar nota inteira de 1 a 5 e comentário de texto simples entre 1 e 2000 caracteres, desconsiderando espaços externos. SHALL rejeitar valores inválidos e apresentar comentários como texto, sem executar marcação ou conteúdo ativo.

#### Scenario: Nota fora da escala ou texto vazio
- **WHEN** a avaliação contém nota fracionária, fora de 1..5 ou comentário vazio/apenas espaços
- **THEN** o sistema informa erro de campo e não publica dados parciais

#### Scenario: Comentário contém marcação
- **WHEN** texto inclui conteúdo semelhante a HTML ou script
- **THEN** a apresentação não executa esse conteúdo

### Requirement: Uma avaliação por participação
O sistema SHALL permitir no máximo uma avaliação por reserva realizada, independente de UUIDs diferentes, instalações ou reenvios. Exclusão SHALL preservar a unicidade da participação, impedindo republicação como nova avaliação nesta versão.

#### Scenario: Dois envios concorrentes
- **WHEN** o titular envia simultaneamente avaliações diferentes para a mesma reserva
- **THEN** uma é criada e a outra recebe conflito de duplicidade, sem contagem dobrada

#### Scenario: Resposta de criação se perde
- **WHEN** uma avaliação aceita é reenviada com a identidade original
- **THEN** o sistema devolve a avaliação anterior sem criar segunda avaliação

#### Scenario: Outra experiência do mesmo prestador
- **WHEN** o turista conclui uma segunda reserva distinta do mesmo serviço
- **THEN** pode avaliar essa outra participação uma vez

### Requirement: Edição e exclusão pertencem ao autor
O sistema SHALL permitir ao autor editar nota/comentário a qualquer momento após conclusão, informando a versão conhecida e data da edição. SHALL permitir exclusão lógica terminal pelo autor, retirando-a da apresentação e agregados. Prestadores SHALL não editar ou excluir avaliações recebidas.

#### Scenario: Autor atualiza comentário
- **WHEN** envia edição válida sobre a versão atual
- **THEN** a mesma avaliação recebe novos valores e data de edição sem aumentar a contagem

#### Scenario: Dois aparelhos editam a avaliação
- **WHEN** chega edição ou exclusão baseada em versão anterior
- **THEN** o servidor rejeita com conflito e preserva a versão canônica para revisão

#### Scenario: Autor exclui e tenta criar outra
- **WHEN** exclui sua avaliação e depois tenta republicar na mesma participação
- **THEN** a excluída deixa a listagem e a contagem, mas nova avaliação dessa reserva é impedida

#### Scenario: Prestador tenta remover crítica
- **WHEN** o dono do serviço tenta editar ou excluir comentário do turista
- **THEN** a operação é negada mesmo que a oferta e a reserva lhe pertençam

### Requirement: Apresentação pública preserva privacidade
O sistema SHALL apresentar avaliações reais na oferta e consulta agregada do prestador com nota, texto, datas públicas e primeiro nome do autor. SHALL omitir e-mail, telefone, identificação privada, dados de acompanhantes, voucher, agenda da reserva e evidência de missão.

#### Scenario: Visitante consulta avaliações
- **WHEN** uma pessoa consulta avaliações públicas paginadas
- **THEN** recebe somente a projeção pública, sem poder recuperar detalhes privados da participação pelo conteúdo da avaliação

### Requirement: Agregados correspondem a avaliações visíveis
O sistema SHALL calcular média aritmética das notas não excluídas e quantidade de avaliações únicas por oferta e prestador, sem ponderar por acompanhantes. SHALL apresentar média com uma casa decimal e, sem avaliações, média nula, contagem zero e “Ainda sem avaliações”.

#### Scenario: Duas avaliações válidas
- **WHEN** a oferta tem notas 3 e 5 de participações distintas
- **THEN** apresenta média 4,0 e contagem 2, independente do tamanho dos grupos

#### Scenario: Edição e exclusão afetam média
- **WHEN** a nota 3 vira 4 e depois a avaliação de nota 5 é excluída
- **THEN** o agregado passa de 4,0/2 para 4,5/2 e depois 4,0/1, refletindo as mesmas avaliações listadas

#### Scenario: Oferta ou prestador sem avaliações
- **WHEN** não existem avaliações públicas válidas para o alvo
- **THEN** não mostra estrelas demonstrativas nem trata zero como nota recebida

### Requirement: Rascunhos não alteram reputação pública
O sistema SHALL persistir operações de avaliação suportadas offline como pendentes, preservando a última avaliação canônica recebida. SHALL atualizar reputação pública somente após aceite e identificar a data dos dados salvos.

#### Scenario: Autor edita sem conexão
- **WHEN** prepara nova nota enquanto offline
- **THEN** vê a alteração pendente separada da publicação anterior e a média pública não muda por esse rascunho

#### Scenario: Lista salva é consultada offline
- **WHEN** o turista consulta avaliações previamente sincronizadas sem rede
- **THEN** vê os dados reais salvos com indicação de possível desatualização e nenhuma avaliação de demonstração como substituta
