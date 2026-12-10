# Spec Delta

## Purpose

Permitir que cada oferta dos quatro perfis de prestador tenha apresentação pública própria, preservada localmente e publicada com mídia e sincronização compatíveis com dados existentes.

## ADDED Requirements

### Requirement: Dados públicos próprios da oferta
O sistema SHALL exigir nos novos formulários de barco, trilha, artesanato e refeição título público, descrição própria da oferta, comunidade/localidade e preço positivo com unidade explícita. A descrição do prestador SHALL permanecer independente. O dono SHALL poder completar esses dados em uma oferta antiga sem criar outra oferta.

#### Scenario: Cadastro completo em cada categoria
- **WHEN** o prestador confirma uma oferta com título e comunidade de até 255 caracteres, descrição de até 10000 caracteres e preço positivo de até 99999999,99 com duas casas decimais
- **THEN** o sistema salva os dados próprios da oferta sem alterar a descrição do perfil e mantém a categoria correspondente ao prestador

#### Scenario: Campos obrigatórios ou valores inválidos
- **WHEN** o prestador confirma com texto obrigatório vazio após remover espaços, preço ausente, zero, negativo, não finito ou acima dos limites, ou unidade incompatível
- **THEN** o sistema identifica os campos inválidos e mantém os valores no formulário sem gravar uma oferta incompleta como novo cadastro enriquecido

#### Scenario: Duas ofertas do mesmo prestador
- **WHEN** o dono cadastra descrições e localidades distintas em duas ofertas
- **THEN** cada oferta conserva seu próprio conteúdo e nenhuma recebe automaticamente a descrição geral do prestador

#### Scenario: Dono completa oferta antiga
- **WHEN** o dono abre o formulário da oferta existente e preenche os novos campos obrigatórios
- **THEN** o sistema atualiza a mesma identidade de oferta, conserva os dados operacionais e enfileira a alteração com a versão existente

### Requirement: Preços e unidades respeitam a categoria
O sistema SHALL usar BRL com preço por assento em barco, por pessoa em trilha, por peça em artesanato e por porção em refeição. SHALL coletar preço de trilha e preservar os preços já existentes nas outras categorias. A unidade SHALL ser explícita no formulário e na projeção pública, sem cálculo de total de reserva.

#### Scenario: Guia informa preço
- **WHEN** o guia cadastra uma trilha com preço válido
- **THEN** o preço por pessoa é salvo localmente, enviado ao servidor e disponibilizado ao turista com a unidade correta

#### Scenario: Categorias com preço existente
- **WHEN** um barco, artesanato ou refeição é salvo e sincronizado
- **THEN** o preço é apresentado respectivamente por assento, peça ou porção, sem um segundo valor comercial divergente

### Requirement: Preservação das informações operacionais
O sistema SHALL preservar os campos específicos e seus limites atuais ao enriquecer uma oferta. Informações sem equivalente em uma categoria SHALL permanecer ausentes, sem duração, horários ou capacidade inventados.

#### Scenario: Barco enriquecido
- **WHEN** o dono salva título, descrição, comunidade e capa de um barco
- **THEN** nome da embarcação, origem, destino, partida, capacidade de 1 a 12, ocupação e preço por assento são preservados

#### Scenario: Trilha enriquecida
- **WHEN** o dono salva a apresentação de uma trilha
- **THEN** nome, nível Leve/Moderada/Selva Densa, duração, coordenadas e limite de 1 a 30 pessoas são preservados; coordenadas simuladas ou não capturadas não são promovidas a localização pública real

#### Scenario: Artesanato enriquecido
- **WHEN** o dono salva a apresentação de uma peça
- **THEN** nome, matéria-prima, estoque entre 0 e 99 e preço são preservados, mantendo mínimo de uma peça no cadastro novo

#### Scenario: Refeição enriquecida
- **WHEN** o dono salva a apresentação de uma refeição
- **THEN** tipo, prato, janela com fim posterior ao início, limite de 1 a 100 porções, porções reservadas e preço são preservados

### Requirement: Capa opcional capturada ou selecionada
O sistema SHALL oferecer câmera e galeria com prévia nas quatro categorias. Capa SHALL ser opcional e ter alternativa visual local quando ausente. Cancelamento, permissão negada, imagem inválida ou câmera indisponível SHALL preservar o restante do formulário e informar falhas sem simular captura bem-sucedida.

#### Scenario: Seleção e troca antes de salvar
- **WHEN** o prestador seleciona uma imagem válida de até 5 MiB e depois escolhe outra
- **THEN** a prévia e a capa confirmada correspondem à última seleção e somente essa capa precisa ser enviada

#### Scenario: Interrupção do seletor no Android
- **WHEN** o sistema recupera uma seleção perdida após interrupção do aplicativo
- **THEN** a imagem recuperada é apresentada para confirmação na oferta correta e não é atribuída silenciosamente a outra conta ou oferta

#### Scenario: Sem fotografia
- **WHEN** a oferta válida é confirmada sem capa ou a seleção é cancelada
- **THEN** o cadastro pode ser concluído e apresenta alternativa visual local, sem imagem remota fictícia

### Requirement: Confirmação local durável antes do envio
O sistema SHALL persistir dados, bytes da capa selecionada e operações pendentes vinculadas ao dono antes de comunicar sucesso ou tentar envio. Falhas de gravação SHALL manter o formulário preenchido. Reinício após interrupção SHALL recuperar ou reparar o conjunto sem duplicar a oferta ou perder sua mídia.

#### Scenario: Cadastro offline seguido de reinício
- **WHEN** uma oferta com imagem é confirmada sem internet e o aplicativo é fechado e reaberto
- **THEN** dados, prévia e operações pendentes continuam disponíveis para a conta proprietária

#### Scenario: Falha entre gravação e enfileiramento
- **WHEN** uma etapa de persistência dos dados, bytes ou fila falha ou é interrompida
- **THEN** o sistema não informa publicação concluída e restaura ou recupera um conjunto consistente sem exigir novo cadastro duplicado

### Requirement: Upload dependente e idempotente da capa
O sistema SHALL enviar a capa somente após a confirmação remota da oferta. O reenvio da mesma mídia SHALL ser idempotente e vinculado ao mesmo dono, categoria e oferta. Falha ou conflito SHALL preservar bytes locais e oferecer nova tentativa; resposta antiga SHALL não substituir capa ou edição mais recente.

#### Scenario: Criação falha antes do upload
- **WHEN** a criação remota da oferta falha ou entra em conflito
- **THEN** o upload dependente permanece pendente e não é enviado para uma oferta ainda não confirmada

#### Scenario: Resposta de upload se perde
- **WHEN** o servidor salva a capa mas o cliente não recebe a resposta e reenvia a mesma mídia
- **THEN** o servidor retorna a confirmação da mesma mídia sem duplicar arquivos ou reativar uma capa superada

#### Scenario: UUID de mídia é reutilizado em outra oferta
- **WHEN** uma conta tenta reutilizar o identificador de mídia associado a outra categoria ou oferta
- **THEN** o servidor recusa a associação sem revelar ou modificar a mídia alheia

#### Scenario: Capa é confirmada
- **WHEN** o upload é concluído para qualquer uma das quatro categorias
- **THEN** o catálogo próprio recebe a versão canônica e a projeção pública passa a referenciar a capa correta, conservando os bytes privados locais

### Requirement: Compatibilidade com ofertas e filas antigas
O sistema SHALL migrar dados sem apagar ofertas, imagens, identidades, versões, autoria ou operações pendentes. Campos novos ausentes SHALL ser tratados como desconhecidos, com título derivado dos dados próprios disponíveis e avisos de ausência. Clientes e filas anteriores SHALL continuar aceitos sem apagar dados enriquecidos já salvos.

#### Scenario: Oferta anterior sem novos campos
- **WHEN** um registro antigo é lido após a atualização
- **THEN** ele continua acessível com título derivado, descrição e localidade identificadas como não informadas e, em trilha sem preço, “Preço não informado”, sem assumir gratuidade

#### Scenario: Reenvio de payload antigo
- **WHEN** uma operação anterior à atualização não inclui os campos de apresentação
- **THEN** ela continua sincronizável e os novos campos remotos já existentes não são zerados ou substituídos por valores ausentes

#### Scenario: Registro antigo sem dono
- **WHEN** a migração encontra um item ou imagem sem autoria verificável
- **THEN** ele permanece separado dos dados privados da conta atual e não é publicado nem enfileirado automaticamente

### Requirement: Publicação segura dos dados enriquecidos
O sistema SHALL projetar somente ofertas publicadas de prestadores verificados. SHALL expor título, descrição própria, comunidade, preço/unidade, capa e dados específicos públicos por lista permitida. E-mail, telefone, metadados profissionais privados, coordenadas precisas, caminhos locais e estados privados de sincronização SHALL ficar fora da projeção pública.

#### Scenario: Oferta completa chega ao catálogo
- **WHEN** os dados de uma oferta publicada de prestador verificado são sincronizados
- **THEN** o catálogo público oferece os valores cadastrados e identificação pública do prestador sem reutilizar a descrição geral como descrição da oferta

#### Scenario: Conta ou categoria não autorizada
- **WHEN** outra conta ou perfil incompatível tenta ler dados privados, alterar a oferta ou anexar uma capa
- **THEN** a operação é negada sem alterar o registro nem expor bytes, arquivos privados ou fila da conta proprietária

#### Scenario: Conta muda durante a sincronização
- **WHEN** outra conta se torna ativa enquanto há operações ou respostas pendentes
- **THEN** a nova sessão não lê nem envia dados privados ou imagens da sessão anterior, e respostas atrasadas não são aplicadas ao dono errado
