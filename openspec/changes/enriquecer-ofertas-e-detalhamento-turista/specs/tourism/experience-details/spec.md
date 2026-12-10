# Spec Delta

## Purpose

Oferecer ao turista os detalhes públicos reais de uma oferta selecionada, mantendo continuidade de navegação e consulta do conteúdo salvo mesmo sem conexão.

## ADDED Requirements

### Requirement: Identidade pública independente da sincronização por conta
O sistema SHALL atribuir identidade pública única e imutável a cada oferta, independente do UUID usado pelo dono para sincronizar operações. Ofertas de contas distintas SHALL continuar distinguíveis mesmo com UUID privado igual. Conteúdo legado SHALL continuar consultável offline até ser reconciliado com a projeção pública nova.

#### Scenario: Contas diferentes reutilizam um UUID privado
- **WHEN** duas contas sincronizam ofertas da mesma categoria com o mesmo UUID privado
- **THEN** as ofertas recebem identidades públicas distintas e seus cards, detalhes e capas não se sobrescrevem no cache

#### Scenario: Mudança de identidade pública legada
- **WHEN** a nova projeção de uma oferta antes salva com identidade legada é sincronizada
- **THEN** o cache substitui a entrada legada pela identidade canônica sem modificar dados privados ou operações pendentes

### Requirement: Abertura dos detalhes da oferta selecionada
O sistema SHALL abrir uma página detalhada ao tocar em um card do catálogo, usando a identidade pública estável da oferta e a projeção já sincronizada. SHALL apresentar capa, título, categoria, comunidade, preço/unidade, descrição completa e identificação pública do prestador, sem depender do acesso ao cadastro privado.

#### Scenario: Turista abre uma oferta sincronizada
- **WHEN** o turista toca no card de uma oferta que contém dados enriquecidos
- **THEN** o detalhe apresenta os mesmos valores reais de título, capa, comunidade e preço do card, além da descrição integral e nome e função públicos do prestador

#### Scenario: Duas ofertas têm o mesmo título
- **WHEN** o turista abre uma dentre duas ofertas com título igual
- **THEN** o detalhe corresponde à identidade do card tocado e não seleciona a oferta apenas pelo título ou nome do prestador

#### Scenario: Oferta não está disponível no cache
- **WHEN** a identidade solicitada não tem registro público salvo
- **THEN** o sistema mostra “Oferta não disponível no conteúdo salvo”, permite voltar e não usa outra oferta nem dados demonstrativos como substitutos

### Requirement: Detalhes específicos respeitam a categoria
O sistema SHALL apresentar as informações públicas específicas existentes em cada categoria e omitir atributos sem aplicação ou desconhecidos. Capacidade, estoque e porções SHALL representar a última informação sincronizada, sem prometer disponibilidade comercial em tempo real.

#### Scenario: Detalhe de barco
- **WHEN** uma saída de barco é aberta
- **THEN** aparecem embarcação, origem, destino, horário de partida e capacidade cadastrados, sem inventar duração ou data de viagem

#### Scenario: Detalhe de trilha
- **WHEN** uma trilha é aberta
- **THEN** aparecem duração, dificuldade e limite de pessoas cadastrados, sem exibir coordenadas privadas ou simuladas como localização pública

#### Scenario: Detalhe de artesanato
- **WHEN** uma peça é aberta
- **THEN** aparecem matéria-prima e estoque informado, sem preencher duração, dificuldade ou capacidade de passageiros

#### Scenario: Detalhe de refeição
- **WHEN** uma refeição é aberta
- **THEN** aparecem tipo, prato, janela de atendimento e limite de porções cadastrados, sem tratar porções como reserva confirmada do turista

### Requirement: Apresentação honesta dos dados ausentes
O sistema SHALL manter registros antigos consultáveis com título derivado e avisos claros para descrição, comunidade ou preço ausentes. SHALL usar alternativa visual local para capa ausente, inválida ou não baixada. SHALL não apresentar a descrição geral do prestador como se fosse descrição da oferta.

#### Scenario: Trilha antiga sem preço e descrição
- **WHEN** o turista abre uma trilha antiga sem os novos campos
- **THEN** o detalhe usa o nome existente, mostra “Descrição não informada”, “Comunidade/localidade não informada” e “Preço não informado”, sem preço zero, gratuidade ou conteúdo de exemplo

#### Scenario: Capa não pode ser carregada
- **WHEN** a oferta tem URL de imagem mas os bytes não estão disponíveis ou são inválidos
- **THEN** card e detalhe mostram alternativa visual com semântica acessível sem bloquear os textos, a navegação ou a consulta offline

### Requirement: Retorno preserva o estado do catálogo
O sistema SHALL preservar texto da busca, categoria selecionada, itens carregados e posição da lista ao abrir e fechar o detalhe, pelo botão de voltar ou pelo retorno do sistema. Abrir detalhes SHALL não reiniciar a busca, substituir a página do catálogo nem exigir nova consulta remota.

#### Scenario: Retorno ao catálogo filtrado e rolado
- **WHEN** o turista pesquisa, filtra uma categoria, carrega mais resultados, rola a lista, abre um card e volta
- **THEN** encontra a mesma busca, categoria, conjunto de itens e posição anterior da lista

#### Scenario: Rede é perdida durante o detalhe
- **WHEN** o turista perde a conexão após abrir os detalhes e retorna
- **THEN** o catálogo continua com os resultados e estado anteriores, sem espera por uma requisição para voltar

### Requirement: Consulta de detalhes e capas sem conexão
O sistema SHALL salvar o conteúdo público completo para consulta posterior e persistir as capas baixadas, sem depender apenas de cache de imagens em memória. SHALL informar a data da última sincronização e possível desatualização. Falha ao baixar capa SHALL não impedir salvar e consultar o texto do detalhe.

#### Scenario: Cache é consultado após reinício
- **WHEN** dados públicos e capa foram sincronizados, o aplicativo é encerrado e reaberto sem internet
- **THEN** o turista consegue acessar o catálogo salvo e abrir o detalhe com os dados e a capa persistidos, sem autenticação remota obrigatória para essa consulta pública

#### Scenario: Dados chegam mas imagem falha
- **WHEN** os dados públicos são sincronizados e o download da capa falha
- **THEN** o detalhe continua disponível offline com alternativa visual e o download pode ser tentado novamente quando houver conexão

#### Scenario: Nova versão pública é sincronizada
- **WHEN** chegam alterações de descrição, preço, comunidade ou capa de uma oferta
- **THEN** o cache passa a refletir a nova versão recebida sem duplicar o item, e uma resposta anterior não sobrepõe dados mais recentes

#### Scenario: Conteúdo ainda não foi sincronizado
- **WHEN** não existe cache público e o aplicativo é aberto sem internet
- **THEN** o sistema informa que não há conteúdo salvo e não preenche o catálogo com exemplos

### Requirement: Entrada pública offline preserva isolamento
O sistema SHALL permitir consultar o catálogo público salvo a partir da tela inicial em modo somente de leitura. Esse acesso SHALL não restaurar identidade privada, liberar painéis de prestadores, mostrar perfis privados ou disparar envio de operações de outra conta.

#### Scenario: Consulta pública na tela inicial
- **WHEN** o usuário aciona “Consultar catálogo salvo” sem conexão
- **THEN** o sistema abre somente a projeção pública e seus detalhes, mantendo o acesso privado sujeito ao fluxo autenticado existente

### Requirement: Barra inferior com ação provisória para RF03
O sistema SHALL exibir no detalhe uma barra inferior com preço unitário cadastrado, ou sua ausência, e o botão “Agendar Experiência Direta”. Nesta mudança, o toque SHALL informar “Agendamento ainda não disponível. Nenhuma reserva foi criada.”, mantendo a página aberta. A ação SHALL constituir um ponto substituível de integração futura com RF03.

#### Scenario: Toque na ação enquanto não existe reserva real
- **WHEN** o turista toca em “Agendar Experiência Direta”, online ou offline, em qualquer categoria
- **THEN** recebe a mensagem provisória sem criação de voucher, confirmação, chamada de reserva, fila de agendamento, alteração de estoque, ocupação ou porções

#### Scenario: Preço unitário na barra
- **WHEN** a barra inferior é apresentada
- **THEN** exibe o preço e unidade da oferta sem multiplicadores fixos, total simulado, datas, horários ou quantidades de reserva predefinidos

### Requirement: Detalhe acessível sem elementos comerciais fictícios
O sistema SHALL manter leitura, rolagem e ação inferior acessíveis em telas pequenas e com texto ampliado, sem cobrir a descrição. SHALL mostrar apenas identificação e verificação reais do prestador, sem avaliações, selos de Passaporte Verde, avatar ou promessas financeiras inventadas.

#### Scenario: Conteúdo longo em tela pequena
- **WHEN** uma oferta com título e descrição longos é aberta com texto ampliado
- **THEN** o conteúdo pode ser lido por rolagem, o botão tem nome acessível e a barra respeita a área segura sem ocultar o fim do texto

#### Scenario: Prestador não tem avatar ou avaliações públicas
- **WHEN** o detalhe apresenta a identificação pública do prestador
- **THEN** mostra nome e função com alternativa visual neutra, sem acrescentar avatar, nota, número de avaliações ou selos inexistentes
