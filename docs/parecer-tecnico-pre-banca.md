# Parecer técnico do Banzeiro Tour

Material de estudo para o pitch da pré banca de TCC

29 de outubro de 2026

## 1 Arquitetura geral do projeto

### 1 1 Visão de conjunto

O sistema adota uma arquitetura cliente-servidor com processamento e persistência também no cliente. O Flutter apresenta as telas e executa os fluxos locais. O Hive CE guarda os dados usados pela interface e as intenções de envio. A API recebe requisições HTTP em JSON, autentica o usuário, aplica regras de validação e autorização e mantém o catálogo remoto em um banco relacional. As imagens enviadas são armazenadas por meio do sistema de arquivos configurado no Laravel. [R1 a R3, R9 a R12]

```mermaid
flowchart TB
    U[Turista ou prestador] --> P[Interface Flutter]
    P --> C[Controlador e repositórios]
    C <--> H[Hive CE no dispositivo]
    H --> O[Fila persistente de operações]
    O --> S[Motor de sincronização]
    S <--> A[API Laravel e Sanctum]
    A <--> B[Banco relacional]
    A <--> M[Armazenamento de mídia]
    A --> V[Projeção pública de experiências]
    V --> S
    S --> H
```

A base local é a fonte de leitura imediata das telas de catálogo. O servidor é a referência para a identidade remota, a versão aceita e a projeção pública compartilhada entre dispositivos. Isso permite distinguir três situações: um item salvo no aparelho; um item confirmado pelo servidor; e um item efetivamente recebido pelo aparelho de outro usuário.

O backend é uma aplicação Laravel única, organizada internamente por responsabilidades. Não há necessidade de caracterizá-lo como microserviços. No Flutter, existe separação em apresentação, domínio, dados e serviços centrais, com injeção de dependências feita explicitamente na inicialização. Essa organização aproxima-se de uma arquitetura em camadas; o código não exige a afirmação de uma implementação integral de Clean Architecture.

### 1 2 Tecnologias e responsabilidades

| Elemento | Papel no projeto |
| --- | --- |
| Flutter e Dart | Interface, navegação, formulários, estado e execução dos fluxos locais |
| Hive CE e Hive CE Flutter | Persistência das caixas locais de catálogo, perfis, fila, mídia e metadados |
| Pacote http | Comunicação JSON e upload multipart com a API |
| flutter_secure_storage | Armazenamento do token de autenticação |
| image_picker | Seleção de imagem pela câmera ou galeria no cadastro de artesanato |
| Laravel e Eloquent | API, regras, autorização, modelos e persistência relacional |
| Laravel Sanctum | Emissão e validação de tokens de acesso às rotas privadas |
| Flutter Test e PHPUnit | Verificações automatizadas de regras, repositórios, serviços, telas e API |
| OpenSpec | Registro de propostas, decisões, requisitos e tarefas de mudanças |

Os manifestos declaram Dart ^3.13.5, Laravel ^13.17, PHP ^8.3 e Sanctum ^4.3. Esses valores são restrições de dependência do repositório, e não uma certificação de todos os ambientes em que a aplicação já foi executada. O banco padrão definido na configuração Laravel é SQLite; o driver efetivo pode ser alterado por configuração de ambiente. O Hive local e o banco relacional remoto têm papéis distintos. [R1, R3, R9, R16]

Há também um diretório de protótipo React em `prototype/bolt-react`. A aplicação funcional analisada usa `lib/` e `api/`; a existência desse protótipo não significa que React faça parte do caminho de execução do aplicativo Flutter.

### 1 3 Organização do aplicativo

Em `lib/presentation`, ficam telas de autenticação, exploração turística, painéis e formulários. O `ProviderCatalogController` estende `ChangeNotifier`: mantém estados de carregamento, sucesso e erro; executa gravações; e notifica os componentes que precisam reconstruir a interface. Os escopos `ProviderCatalogScope` e `OfflineSyncScope` disponibilizam controlador e serviços na árvore de widgets. Não é necessário atribuir ao projeto um gerenciador externo de estado para explicar esse funcionamento. [R2, R4, R13]

Em `lib/domain`, os modelos representam saídas de barco, trilhas, artesanatos, refeições, perfis, experiências públicas e operações de sincronização. Os objetos contêm informações do negócio e metadados como proprietário, versão e estado de sincronização. Validações de texto, preço e horário apoiam a entrada de dados.

Em `lib/data`, os repositórios transformam os modelos em registros persistidos. As interfaces de repositório permitem usar implementações locais e substitutos de teste. Em `lib/core`, ficam inicialização, cliente de API, sessão, coordenação de sincronização, envio, recebimento e resolução de conflitos.

Essa distribuição ajuda a estudar e evoluir o sistema: uma regra de envio não precisa ser escrita dentro do formulário; uma troca no armazenamento não precisa se espalhar por todas as telas; e os serviços podem ser exercitados com respostas remotas simuladas.

### 1 4 Organização da API

As rotas definem os pontos de entrada. Os Form Requests validam o formato e os limites dos dados. As policies verificam o papel e a propriedade dos recursos. Os controllers coordenam o processamento. Os modelos Eloquent representam as tabelas e relações. Os Resources definem a forma das respostas e a projeção pública. As migrations descrevem a evolução do esquema, enquanto factories e seeders apoiam desenvolvimento e testes. [R9 a R12]

Essa sequência é relevante na defesa: esconder um botão na interface não protege uma operação remota. A API precisa verificar quem fez a requisição e qual recurso essa pessoa pode consultar ou alterar.

## 2 Perfis e modelo de dados

### 2 1 Identidade e especialização

A entidade `User` concentra nome, e-mail, senha e `profile_type`. O perfil turista se relaciona a `TouristProfile`, que recebe preferências de viagem. Os prestadores se relacionam a `ProviderProfile`, com telefone, descrição do serviço, metadados profissionais e estado de verificação. O cadastro cria usuário e perfil especializado dentro de uma transação do banco. [R10]

Cada usuário recebe um dos cinco papéis previstos. A tela de destino é resolvida a partir desse papel: turista acessa a exploração; barqueiro acessa saídas; guia acessa trilhas; artesã acessa produtos; cozinheira acessa cardápios.

### 2 2 Catálogos por atividade

| Perfil | Registro principal | Informações e controles presentes |
| --- | --- | --- |
| Barqueiro | Saída de barco | Embarcação, origem, destino, horário, capacidade, ocupação e preço por vaga |
| Guia | Trilha | Nome, nível, duração e limite de pessoas |
| Artesã | Artesanato | Nome, matéria-prima, foto, quantidade e preço |
| Cozinheira | Refeição | Tipo, prato, janela de atendimento, limite de porções, porções reservadas e preço |
| Turista | Experiência pública | Categoria, título, prestador, descrição, preço quando disponível e disponibilidade informada |

Os modelos remotos de catálogo possuem chave relacional, `user_id`, `client_uuid`, versão, estado de publicação e datas. O UUID nasce no cliente para identificar o item antes da comunicação com o servidor. A chave numérica remota pode ser recebida depois, sem substituir essa identidade local. A restrição de unicidade combina usuário e UUID em cada tabela de catálogo. [R5, R11]

No aparelho, `owner_user_id` delimita os registros privados da conta ativa. As experiências públicas ocupam uma coleção separada, com um subconjunto de campos adequado à vitrine. Os dados públicos podem ser compartilhados no cache do dispositivo; os catálogos privados, as operações de envio e os cursores são tratados com escopo de proprietário.

### 2 3 Regras operacionais

A API limita a capacidade de uma saída a 1–12 pessoas, o grupo de uma trilha a 1–30, o estoque de artesanato a 0–99 peças e a oferta de refeições a 1–100 porções. Valores de preço devem ser positivos. Ocupação e porções reservadas não podem ultrapassar seus respectivos limites. No Flutter, validadores e controles ajudam a impedir entradas incompatíveis antes do envio. [R5, R11]

Esses controles organizam a oferta e os indicadores dos painéis. Entretanto, ajustar um contador de reservas de refeições é diferente de possuir um sistema de compra ou reserva turística completo: não há, nesse fluxo, uma transação que associe turista, confirmação, pagamento e baixa global de disponibilidade.

## 3 Processo realizado pela aplicação

### 3 1 Inicialização

O `main()` inicializa os serviços do Flutter e chama `AppBootstrap.initialize()`. A inicialização abre o Hive, aplica migrações locais e monta repositórios, cliente remoto, despachante, receptor e coordenador. Em seguida, o controlador carrega os catálogos locais, os callbacks são associados e um perfil previamente salvo pode ser restaurado no controlador. [R2, R3, R6]

O aplicativo instala um observador do ciclo de vida e inicia uma tentativa de sincronização sem aguardar seu término para chamar `runApp()`. Dessa forma, a rede não é condição para concluir essa etapa de montagem da interface. A abertura e a leitura do armazenamento local, por outro lado, fazem parte da inicialização aguardada.

Há uma distinção decisiva: restaurar o perfil em cache não resolve automaticamente a navegação para o painel. O `MaterialApp` continua usando `LoginView` como tela inicial. Portanto, o código já preserva o contexto local, mas ainda precisa de uma política de retomada de sessão que libere a navegação offline de maneira consistente após fechar e reabrir o aplicativo.

### 3 2 Cadastro e autenticação

O usuário informa dados e escolhe um perfil. Para turistas, o cadastro exige preferências de viagem; para prestadores, telefone, descrição e metadados profissionais. O Flutter envia a solicitação à API. O servidor valida os dados, cria usuário e perfil e retorna um token. No login, a API confere e-mail e senha e emite um token quando a autenticação é válida. [R7, R9, R10]

A senha possui cast de hash no modelo remoto. O aplicativo guarda o token com `flutter_secure_storage`, em vez de depender da senha para cada operação posterior. As requisições privadas incluem `Authorization: Bearer ...`. Falha de rede, credenciais inválidas e rejeições de validação possuem tratamentos distintos no cliente.

Ao ativar uma nova conta, a transição de sessão aguarda um ciclo de sincronização que já esteja em andamento antes de substituir o token. Depois grava o token, ativa o perfil local recebido, troca os repositórios para o proprietário correto e solicita uma nova sincronização. O coordenador também usa uma geração de sessão para descartar a continuação de resultados de uma sessão anterior. Isso reduz a possibilidade de misturar contexto de contas durante a troca. [R6, R7]

Cadastro de conta e cadastro de item são processos diferentes. O primeiro depende do servidor; o segundo pode acontecer no aparelho, dentro de um painel já acessível.

### 3 3 Trabalho do barqueiro

O barqueiro cadastra a embarcação e a rota, escolhe o horário e informa capacidade e preço por vaga. Uma nova saída começa com ocupação zero no formulário atual. O formulário valida a entrada e chama o controlador. O controlador prepara o estado pendente e delega ao repositório. Após a persistência, a lista local é atualizada e o painel pode calcular ocupação e valor associado às vagas registradas.

Essa atualização não depende da publicação imediata. O indicador de sincronização permite distinguir uma saída presente no aparelho de uma saída confirmada pelo servidor. A ação de validação de voucher ainda apresenta aviso de disponibilidade futura e não deve ser demonstrada como validação operacional concluída.

### 3 4 Trabalho do guia

O guia informa nome, dificuldade, duração e capacidade da trilha. O registro é salvo no catálogo local e entra na fila. O painel apresenta as informações da vivência e o estado de sincronização. [R13, R14]

A mensagem “Trilha publicada no catálogo” exibida após salvar representa a conclusão do fluxo local. Ela não comprova que o servidor já recebeu o item. Na apresentação, convém explicar essa diferença e utilizar o indicador de sincronização como referência do estado remoto.

### 3 5 Trabalho da artesã

A artesã registra nome, matéria-prima, quantidade, preço e, opcionalmente, uma foto. A imagem pode vir da câmera ou da galeria; o fluxo prevê recuperação de seleção interrompida em situações atendidas pelo `image_picker`. Os bytes da foto são guardados localmente, e o registro recebe um caminho interno para sua leitura no aparelho. [R4, R13]

O item e sua intenção de envio são persistidos. Quando há imagem, outra operação registra o upload da mídia, associado ao mesmo item e proprietário. O painel apresenta o produto e permite ajustar o estoque; o ajuste também volta à fila como alteração local. Posteriormente, a API recebe a imagem e retorna uma URL remota, que passa a ser associada ao artesanato.

Essa divisão permite manter a fotografia capturada no aparelho sem esperar o upload. Ela também exige acompanhamento separado: um item pode ter seus dados enviados enquanto a imagem ainda precisa ser transmitida.

### 3 6 Trabalho da cozinheira

A cozinheira escolhe o tipo de refeição, informa prato, preço, horário inicial e final e capacidade de atendimento. A validação do formulário exige uma janela em que o fim seja posterior ao início. O cardápio é salvo no aparelho, aparece no painel e fica pendente de envio. [R5, R13]

O painel permite ajustar porções reservadas, respeitando o limite do cardápio. Essas alterações são persistidas e enfileiradas. O indicador representa controle operacional informado pelo prestador; a aplicação ainda não o conecta a um processo completo de pedido e pagamento realizado pelo turista.

### 3 7 Descoberta pelo turista

A tela Explorar lê primeiro o repositório de experiências públicas no Hive. Os cards apresentam a projeção recebida do servidor, com categoria, título, nome do prestador, descrição, preço quando existente e disponibilidade informada. A busca e a seleção de categorias filtram os itens já carregados, sem exigir nova consulta remota a cada digitação. [R8, R12, R15]

O turista pode solicitar atualização, puxar a lista para atualizar ou acionar o carregamento de mais experiências. Essas ações usam o coordenador; os dados recebidos são persistidos e a tela relê o cache. Se a comunicação falhar, o conteúdo já salvo continua disponível. Se o cache estiver vazio, a interface apresenta um estado vazio.

O endpoint público não exige autenticação. Entretanto, a navegação atual leva à tela Explorar depois do login, e o ciclo geral do coordenador começa pela consulta autenticada de perfil. Portanto, API pública e exploração anônima completa no aplicativo não são capacidades equivalentes no estado atual.

## 4 Funcionamento do offline first

### 4 1 O significado no Banzeiro Tour

Offline first significa estruturar a operação local como caminho normal de uso. Neste projeto, o formulário grava no armazenamento do aparelho e a tela usa os dados locais; a comunicação com a API ocorre depois, por serviços próprios. Uma conexão disponível não elimina essa passagem pela base local. [R3 a R8]

É útil distinguir os dois lados do mecanismo. Para escrita, o prestador cria ou altera um registro local e deixa uma intenção de envio. Para leitura, o turista consulta uma cópia persistida do conteúdo público. A primeira modalidade conserva trabalho ainda não publicado; a segunda conserva acesso a informações já recebidas.

Essa arquitetura oferece disponibilidade local ao custo de atualização global adiada. Durante uma desconexão, o aparelho não sabe necessariamente o estado mais recente de outro aparelho ou do servidor. O benefício é a continuidade do registro e da consulta, com a necessidade de tratar pendências e divergências explicitamente.

### 4 2 O que fica no dispositivo

O esquema local tem versão 2 e organiza caixas para os quatro catálogos, fotos de artesanato, perfis, experiências públicas, fila de sincronização, metadados, mídia pendente e registros legados. A versão permite evoluir a estrutura entre execuções. [R3]

Na migração de dados antigos, itens sem proprietário não são atribuídos automaticamente à conta que entrou depois. Eles são movidos para uma coleção de registros legados. A intenção é evitar que uma mudança de versão publique conteúdo cuja autoria não esteja estabelecida.

O token usa armazenamento seguro próprio. As caixas Hive são abertas sem configuração explícita de criptografia nesse código. Assim, isolamento lógico por usuário e proteção criptográfica da base local são temas diferentes; não cabe afirmar que toda a informação offline está criptografada apenas porque o token está protegido.

### 4 3 Gravação local e fila de saída

```mermaid
flowchart LR
    F[Formulário validado] --> I[UUID e proprietário]
    I --> L[Gravação do item no Hive]
    L --> Q[Operação persistida na outbox]
    Q --> T[Painel atualizado com pendência]
    T --> E[Envio em ciclo posterior]
    E --> R[Confirmação e versão do servidor]
```

O repositório prepara uma operação com UUID próprio, proprietário, tipo de catálogo, identidade do item, payload, data, estado e contador de tentativas. Se já houver uma operação não concluída para o mesmo item e tipo de ação, a intenção pode ser atualizada em vez de criar uma fila de cópias do mesmo trabalho. Esse comportamento aproxima a fila de uma representação da alteração a transmitir, e não de um histórico completo de cada toque na interface. [R4, R5]

O item é salvo e a operação entra na `sync_outbox`. Quando ocorre uma exceção nessa sequência, o código tenta restaurar os valores anteriores. Há uma preocupação concreta com consistência entre item e fila, mas são escritas em caixas distintas com compensação por erro. Isso não deve ser descrito como uma transação ACID indivisível e resistente a qualquer encerramento abrupto do processo.

A confirmação visual de salvamento local significa que o repositório concluiu sua gravação. A visibilidade para outros usuários depende de etapas posteriores. A frase “salvamos sem internet” é defendível nesse contexto; “publicamos para todos sem internet” não é.

### 4 4 Quando a sincronização acontece

Os acionamentos encontrados são a inicialização, a ativação de uma sessão autenticada, o retorno do aplicativo ao primeiro plano e a nova tentativa solicitada pela interface de exploração. Existe um método para receber indícios de conectividade, mas o observador conectado ao aplicativo usa o evento de retomada. [R2, R6, R15]

Não há, nessa implementação, um serviço persistente do sistema operacional que mantenha o envio com o app encerrado, nem um monitor de rede integrado que garanta disparo imediato a cada retorno da internet. Salvar um formulário também não chama diretamente o coordenador. Por isso, uma descrição precisa é “sincronização oportunista acionada por eventos”, com tentativas quando um desses eventos acontece.

O coordenador mantém um único ciclo em andamento. Se outro acionamento ocorrer ao mesmo tempo, ele recebe o mesmo trabalho em curso. Isso evita iniciar vários ciclos completos de envio e recebimento de forma sobreposta dentro da mesma instância.

### 4 5 Ordem do ciclo

O coordenador primeiro consulta o perfil remoto com o token atual. Se a consulta funciona e a sessão continua válida, salva o perfil e atualiza o controlador. Depois envia as operações prontas da conta ativa; busca o catálogo próprio compatível com o papel; busca experiências públicas; e solicita recarga dos catálogos exibidos. [R6]

Essa ordem vincula o envio à identidade autenticada. Se o primeiro contato falhar por rede ou autenticação, o ciclo termina com erro e o trabalho local permanece disponível. A mesma ordem também impõe um limite: uma falha em uma etapa anterior pode impedir a atualização da vitrine naquele ciclo, mesmo que o endpoint público seja independente.

No envio, o despachante percorre as operações elegíveis do proprietário, ordenadas por tipo de recurso e data de criação. Marca a operação como em envio e chama o cliente remoto. No sucesso, aplica ao item os dados canônicos, a identidade e a versão recebidas, marca-o como sincronizado e remove a intenção concluída da fila. [R6]

### 4 6 Reenvio e idempotência

Se a rede cair depois de o servidor gravar um novo item, o cliente pode não receber a confirmação. A operação continua pendente de confirmação e pode ser reenviada. O `client_uuid` permite ao servidor reconhecer a criação já recebida: o POST procura o registro por usuário e UUID e o devolve se já existir. A restrição de unicidade reforça esse comportamento. [R6, R11]

Essa é uma estratégia de idempotência para criação. Não significa que toda ação possua exatamente a mesma semântica: atualizações usam PATCH e versão; repetir uma atualização já aplicada pode resultar em conflito de versão. O upload também usa UUID para reconhecer uma mídia anteriormente recebida. É mais preciso defender “reenvio com identificação estável e proteção contra duplicação de criação” do que prometer entrega exatamente uma vez.

Quando uma operação falha, são registrados erro, número de tentativas e horário mínimo da próxima elegibilidade. O intervalo cresce em 1, 2, 4, 8 segundos e assim por diante, até 256 segundos. Esse backoff reduz repetição imediata de falhas, mas não cria um temporizador autônomo: a nova tentativa depende de outro ciclo acionado depois do prazo. [R6]

### 4 7 Estados e feedback

| Estado | Significado prático |
| --- | --- |
| pending | Existe intenção de envio e a publicação ainda está pendente |
| syncing | A operação foi selecionada para uma tentativa de envio |
| synced | O item recebeu confirmação remota; a operação concluída sai da fila |
| failed | A tentativa falhou e preservou informação para nova tentativa |
| conflict | A versão enviada diverge da versão remota |
| draft | Uma alteração foi preservada como rascunho local |
| legacy | Registro antigo sem autoria adequada para sincronização |

A fila e os itens possuem estados relacionados, mas não idênticos em todas as transições. Por exemplo, o despachante marca a operação como `syncing`, enquanto o item não recebe obrigatoriamente essa atualização intermediária. Há componentes visuais preparados para os estados do catálogo; isso não transforma o indicador em uma medição completa de conectividade ou em acompanhamento separado de todo upload. [R5, R6, R13]

### 4 8 Conflitos de versão

Considere um item que foi baixado na versão 1 por dois aparelhos. Um deles altera o registro e recebe a versão 2. Se o outro envia uma alteração ainda baseada na versão 1, a API identifica a divergência e responde HTTP 409, incluindo o estado remoto atual. O despachante preserva snapshots local e remoto e marca o conflito, em vez de substituir silenciosamente a edição local. [R6, R11]

O `CatalogConflictResolver` oferece duas ações na camada de serviço: descartar a alteração local e adotar a versão remota; ou conservar o conteúdo local como rascunho. Os testes exercitam essas ações. Contudo, as telas analisadas não conectam esse resolvedor a uma jornada completa de escolha pelo usuário. Há detecção e preservação implementadas, com interface de resolução ainda a integrar.

O controle por versão também não deve ser apresentado como prova de concorrência resolvida para qualquer volume de acessos. A comparação e o salvamento no controller precisam de fortalecimento transacional para cobrir atualizações simultâneas reais. Essa é uma etapa de consolidação para produção.

### 4 9 Recebimento e cache público

O receptor busca páginas do catálogo remoto e do feed público e persiste o cursor de continuação. Nos itens privados, verifica se há alterações locais pendentes, falhas ou conflitos antes de aplicar a cópia remota. Assim, uma leitura do servidor não apaga indiscriminadamente trabalho que ainda aguarda reconciliação. [R8]

Os cursores atuais são deslocamentos de paginação. Não representam um log de alterações incrementais por versão ou data. Cada chamada recebe uma página; o coordenador não percorre automaticamente todas as páginas até esgotá-las. Na vitrine há ação de carregar mais, enquanto a continuidade da busca privada depende de ciclos posteriores. Mudanças na ordenação durante a paginação e o retorno ao começo da lista merecem evolução.

O cache público faz inclusão ou atualização por identificador. Não há protocolo completo de remoção de itens excluídos ou despublicados. Consequentemente, um item previamente recebido pode continuar aparecendo até existir uma estratégia de invalidação. A disponibilidade apresentada offline é a última informação recebida, não uma garantia atual de vaga ou estoque.

Os textos e metadados públicos são persistidos. As imagens dos cards usam URLs de rede com fallback visual; não há um mecanismo explícito de download persistente de todas as imagens públicas para uso offline. A fotografia local de artesanato tem tratamento próprio e não deve ser confundida com esse cache público de imagens. [R4, R15]

### 4 10 Exemplo completo para explicar à banca

Uma artesã entra no aplicativo enquanto a API está acessível. Depois, com o painel aberto e sem rede, cadastra uma peça com quantidade, preço e foto. O aplicativo grava o item no Hive, guarda a foto e registra as operações de envio. A peça aparece no painel com publicação pendente, embora nenhum outro aparelho tenha recebido esse cadastro.

Quando a conexão retorna, um novo ciclo pode ser acionado ao colocar o aplicativo novamente em primeiro plano. Se o perfil remoto for confirmado e o prazo de tentativa permitir, o sistema envia o item e tenta o upload. O servidor valida e registra os dados. A resposta canônica atualiza a cópia local. A vitrine remota inclui o item publicado de prestador marcado como verificado.

No aparelho de um turista, uma atualização recebe a projeção pública e grava o conteúdo no cache. A partir desse momento, a consulta textual pode continuar sem rede. Se o estoque mudar em outro lugar durante a desconexão, esse turista continuará vendo a última quantidade recebida. A convergência depende de novos ciclos bem-sucedidos e da resolução de eventuais conflitos.

## 5 Publicação segurança e privacidade

O catálogo privado exige autenticação Sanctum. As consultas de catálogo são restritas ao usuário autenticado, e as policies verificam papéis e propriedade. Na criação, a autoria remota deriva da sessão; o sistema não depende de aceitar livremente um `user_id` escolhido pelo cliente. O upload também procura o item do proprietário e passa por autorização. [R9, R11]

A vitrine pública inclui somente registros publicados de prestadores com `verified = true`. Sua projeção fornece dados de apresentação sem publicar automaticamente e-mail, telefone ou metadados profissionais. Essa separação entre modelo operacional e resposta pública é uma decisão favorável à minimização da exposição. [R12]

No estado atual, novos prestadores recebem `verified = true` automaticamente; existe também migração para a política de verificação automática. Portanto, “conta verificada” é um estado de habilitação adotado pelo protótipo. Não comprova análise documental, aprovação por uma associação, certificação de atividade ou validação humana. A governança de homologação deve ser definida e implementada antes de atribuir esse significado ao selo. [R10]

O token possui armazenamento seguro, mas o ciclo completo de expiração, revogação, logout e limpeza de conteúdo sensível precisa ser consolidado. O transporte em produção deve usar HTTPS, conforme a orientação do README; a URL HTTP padrão atende ao ambiente local de desenvolvimento. Essas condições são recomendações de evolução do projeto, e não comprovação de uma implantação já protegida e auditada.

## 6 Avaliação técnica e limites atuais

### 6 1 Pontos favoráveis

A gravação local remove a resposta da API do caminho imediato de cadastro de itens. A fila persistida transforma a sincronização em trabalho que pode sobreviver à reabertura do armazenamento. UUIDs conectam a identidade criada offline à identidade aceita remotamente. A divisão entre coordenador, despachante e receptor torna os processos estudáveis e testáveis. A autoria aparece tanto na camada local quanto no servidor. [R3 a R8, R11]

Também é positivo tratar falhas e conflitos como estados do sistema, em vez de apenas mostrar uma mensagem genérica e perder a intenção de trabalho. A vitrine usa uma projeção pública própria, o que permite reunir ofertas heterogêneas sem copiar todo o cadastro privado para o turista.

### 6 2 Limites que afetam a demonstração

O acesso offline após uma abertura completa ainda precisa ser concluído: o perfil é restaurado, mas a rota inicial continua sendo o login. A demonstração de criação sem rede deve partir de um painel já acessível. A persistência após reinicialização pode ser sustentada pelos testes da base, sem afirmar que toda a navegação de retomada está pronta.

O retorno da conexão não garante envio imediato. É necessário um acionamento do coordenador, e um prazo de backoff pode adiar a elegibilidade. Os painéis de prestador ainda não apresentam um comando explícito completo de gerenciamento de sincronização. O app encerrado não mantém um worker de envio.

Vouchers e liberação de selo apresentam avisos de função futura; a navegação turística fora da exploração também contém ações futuras. Reservas, pagamento, reputação e fechamento de compra não possuem uma jornada transacional concluída nas rotas e telas analisadas. A viabilidade técnica do catálogo não equivale a um marketplace completo.

### 6 3 Riscos a tratar na consolidação

**Recuperação de interrupções:** a fila seleciona operações pendentes ou falhas, mas não há recuperação explícita de uma operação que permaneça em `syncing` após encerramento abrupto. É necessário reclassificar esse trabalho com segurança na próxima inicialização.

**Escrita durante o envio:** as gravações locais não compartilham uma trava ou revisão de operação com o despachante. Uma nova alteração feita enquanto uma resposta antiga chega precisa de proteção adicional para não ser substituída nem ter sua intenção removida indevidamente. Deve haver teste específico desse cenário.

**Confirmação da criação perdida:** a deduplicação por UUID evita uma segunda criação, mas uma resposta canônica anterior pode exigir reconciliação com mudanças feitas localmente antes do reenvio. A idempotência de criação precisa ser combinada à preservação de revisões locais.

**Falhas permanentes:** o despachante aplica tratamento geral de falha e backoff. Convém distinguir problemas transitórios de rede de validação rejeitada, sessão inválida e outras condições que exigem intervenção. Repetir indefinidamente um payload inválido não resolve sua causa.

**Escala do feed:** o controller público reúne registros de diferentes tabelas em memória antes de filtrar e paginar. Essa implementação é compreensível no protótipo, mas não demonstra eficiência para grandes bases. Índices, consulta unificada ou uma projeção materializada podem ser avaliados com medições.

Esses pontos delimitam a maturidade atual. Eles não anulam os mecanismos existentes; indicam onde a equipe deve concentrar a evolução antes de prometer robustez de produção.

## 7 Evidências de verificação

O repositório contém testes de migração e persistência Hive, serialização de modelos, isolamento por proprietário, fila, reenvio, conflito, cliente HTTP, troca de sessão, formulários e exploração turística. Na API, há testes de cadastro, login, relações, autorização de catálogo, esquema e vitrine pública. [R17 a R20]

Um teste integrado local abre bases isoladas de prestador e turista. Ele grava uma saída, fecha e reabre o armazenamento, verifica a permanência da intenção de envio, executa sincronização com um cliente remoto simulado e recebe uma projeção pública em outra base. Essa é uma evidência útil de persistência e integração entre componentes, mas não corresponde a um ensaio completo em dois celulares físicos comunicando-se com a API real. [R18]

Os testes de despachante verificam falha seguida de reenvio e retenção de snapshots em conflito. O teste do resolvedor verifica as opções de descartar e conservar rascunho. Os testes de API verificam regras remotas de forma separada. Juntos, eles aumentam a confiança nos caminhos exercitados; não provam ausência de falhas em cenários ainda não cobertos, como encerramento no meio do envio ou edição concorrente durante a confirmação. [R17, R19, R20]

**Verificação em 29 de outubro de 2026:** `php artisan test --compact` concluiu com 23 testes aprovados e 157 asserções. `flutter test --reporter compact` concluiu com 103 testes aprovados. Esses resultados confirmam a aprovação das suítes executadas nessa data; não substituem o ensaio com usuários e dispositivos reais.

Para apresentar resultados acadêmicos, a equipe deve acrescentar evidências de uso real: tempo para concluir tarefas, compreensão do estado pendente, recuperação após falha, consumo de armazenamento, comportamento com imagens e integridade após reinício. Ganhos de renda, inclusão e adesão precisam de metodologia e coleta próprias.

## 8 Evolução recomendada antes da banca final

**Prioridade 1:** concluir a retomada da sessão e o acesso ao conteúdo local após reabrir o aplicativo sem rede, com política explícita de validade e segurança. Conectar aos painéis um comando de sincronização com resumo de pendências e erros. Ajustar mensagens de salvamento para distinguir cadastro local e publicação remota.

**Prioridade 2:** recuperar operações interrompidas em `syncing`, proteger revisões locais criadas durante o envio, reforçar a atualização remota por versão de forma atômica e classificar erros recuperáveis e definitivos. Testar resposta perdida, repetição de PATCH, conflito real e falha no upload após sucesso do item.

**Prioridade 3:** integrar a escolha de resolução de conflito às telas; evoluir paginação para atualização consistente; propagar remoção e despublicação; registrar data da última atualização e decidir uma política de expiração do cache. Planejar armazenamento e limpeza de mídias pendentes e públicas.

**Prioridade 4:** definir a governança do selo de verificação e consolidar autenticação, revogação, proteção da base local e transporte da API. Validar a operação de arquivos e URLs de mídia no ambiente de demonstração.

**Prioridade 5:** realizar um ensaio de ponta a ponta em dois dispositivos, com API real, perda e retorno de conexão, fechamento do app, troca de contas, conflito e consulta offline do turista. Registrar resultados reproduzíveis. Expandir reserva e pagamento somente com regras próprias de concorrência e confirmação.

## 9 Roteiro sugerido para um pitch de cinco minutos

O tempo abaixo é uma proposta de ensaio e pode ser ajustado às regras da pré-banca. O argumento deve começar pelo usuário e chegar à arquitetura quando ela explicar como o problema é enfrentado.

| Tempo | Mensagem principal |
| --- | --- |
| 0 a 40 segundos | Contexto de uso e problema de depender da conexão para registrar serviços |
| 40 a 80 segundos | Cinco perfis e aproximação entre oferta comunitária e descoberta turística |
| 80 a 130 segundos | Flutter no aparelho, Hive para dados locais e Laravel para compartilhamento |
| 130 a 210 segundos | Exemplo de cadastro offline, fila persistida e confirmação posterior |
| 210 a 255 segundos | Consulta turística em cache e limites de atualização |
| 255 a 300 segundos | Evidências, estágio do protótipo e próximos passos |

### 9 1 Texto base para estudar e adaptar

“O Banzeiro Tour é uma aplicação voltada à organização e à divulgação de experiências de turismo de base comunitária. Nosso recorte reúne turistas e quatro perfis de prestadores: barqueiros, guias, artesãs e cozinheiras. O problema que orienta o projeto é que o registro e a consulta dessas ofertas não deveriam depender de uma conexão contínua durante todo o uso.

Para enfrentar isso, construímos um aplicativo Flutter com armazenamento local em Hive e uma API Laravel. O aplicativo cuida da experiência no aparelho. A API autentica usuários, valida as operações e disponibiliza a vitrine que pode ser recebida por outros usuários.

O diferencial técnico está no offline first dos catálogos. Quando uma artesã cadastra uma peça, por exemplo, o sistema grava os dados no aparelho e registra uma operação pendente. A foto também pode ficar armazenada localmente. A tela já mostra o produto, mesmo sem uma confirmação imediata do servidor.

Depois, um ciclo de sincronização consulta a identidade autenticada, envia o trabalho pendente e recebe os dados remotos. Utilizamos um identificador criado no próprio aparelho para reconhecer o item no reenvio e evitar duplicar sua criação. Nas atualizações, a versão ajuda a detectar se o registro mudou em outro dispositivo. Se houver conflito, o sistema preserva as duas informações para reconciliação.

O turista consulta uma projeção pública das experiências que foram recebidas e salvas. A busca e as categorias funcionam sobre esse conteúdo local. Assim, o aplicativo mantém a consulta do último conteúdo conhecido quando a rede falha, com a ressalva de que preços e disponibilidade podem estar desatualizados.

O protótipo já possui mecanismos de persistência, isolamento por conta e testes dos componentes de sincronização e da API. Nesta etapa, precisamos concluir a retomada de acesso offline após reabrir o app, integrar a resolução de conflitos à interface e realizar ensaios em dispositivos reais. O selo de verificação usa uma regra automática.

Nossa contribuição é demonstrar uma forma de organizar o trabalho local e compartilhar a oferta posteriormente, respeitando as limitações de comunicação do cenário que queremos investigar. A próxima etapa é validar essa experiência com usuários e medir se o fluxo é compreensível, confiável e útil no contexto proposto.”

Esse texto deve ser adaptado ao tempo de fala da equipe. A força da defesa vem da relação entre problema, decisão técnica e demonstração, e não da quantidade de tecnologias citadas.

## 10 Demonstração prática recomendada

### 10 1 Preparação

Ensaiar com a mesma versão do aplicativo, os mesmos dispositivos e o mesmo ambiente da apresentação. Deixar a API acessível e configurar `API_BASE_URL` para um endereço alcançável pelo aparelho. A URL padrão `10.0.2.2` corresponde ao acesso do emulador Android ao computador de desenvolvimento e não deve ser pressuposta em um celular físico. [R1]

Preparar uma conta prestadora e uma conta turista em aparelhos ou instâncias separadas. Carregar previamente a vitrine do turista para que exista conteúdo no cache. Conferir as URLs de mídia e os estados pendentes antes do ensaio. Para demonstrar criação offline, autenticar o prestador e manter o painel aberto antes de interromper a rede.

### 10 2 Sequência para apresentar

1. Mostrar o prestador autenticado e identificar qual catálogo ele pode gerenciar.
2. Interromper a comunicação mantendo o painel acessível e cadastrar um item com nome fácil de reconhecer.
3. Mostrar o item no painel e o estado de publicação pendente. Explicar que salvar no aparelho ainda não o torna visível para o turista.
4. Restabelecer a comunicação, colocar o app em segundo plano e retomá-lo para acionar um novo ciclo. Considerar o prazo de backoff caso já tenha ocorrido falha.
5. Aguardar a confirmação e mostrar o estado sincronizado. Usar um cadastro sem foto no primeiro ensaio reduz variáveis; depois demonstrar mídia separadamente.
6. No aparelho turista, solicitar atualização e localizar o mesmo item na vitrine pública.
7. Interromper a rede do turista e usar busca e categorias sobre os dados já recebidos. Explicar que as imagens remotas podem usar fallback.
8. Encerrar com a distinção entre persistência local, publicação no servidor e atualização em outro aparelho.

### 10 3 O que não usar como prova

Não fechar e reabrir o aplicativo sem rede como se a navegação de retomada já estivesse concluída. Não apresentar a marcação automática de verificação como homologação documental. Não tratar um contador de porções como uma compra concluída.

Se a rede da apresentação falhar, é possível demonstrar o cadastro local e os estados pendentes, explicando o limite do ensaio. Uma gravação previamente realizada pode apoiar a exposição, desde que identificada como gravação, com distinção entre o que está acontecendo ao vivo e o que foi registrado antes.

## 11 Perguntas prováveis da banca

### Por que Flutter

O projeto usa Flutter para concentrar a interface e a lógica do cliente em uma base de código. Isso combina com formulários especializados, componentes compartilhados e persistência local. A presença de diretórios de várias plataformas demonstra preparação estrutural, mas suporte efetivamente validado em cada plataforma precisa ser comprovado por execução e testes específicos.

### Por que usar Hive e um banco no servidor

O Hive atende à persistência no aparelho e ao acesso local das telas. O banco relacional remoto organiza usuários, relações e o catálogo compartilhado. Os dois não são cópias completas um do outro: o aparelho mantém seus catálogos privados, intenções de envio e o subconjunto público recebido.

### O aplicativo funciona totalmente sem internet

O gerenciamento local de catálogos e a consulta de conteúdo recebido são os caminhos offline implementados. Criar uma conta, realizar login, transmitir dados e receber novidades dependem de comunicação com a API. Além disso, a navegação de retomada após abrir o app ainda precisa ser finalizada.

### O que acontece se a pessoa salvar dez vezes sem rede

Os dados permanecem locais, e as intenções para o mesmo item e tipo de operação podem ser consolidadas. Isso evita tratar cada edição como uma nova criação pública. A sincronização transmite o trabalho pendente identificado por UUID, com os cuidados de revisão e concorrência ainda necessários para cenários simultâneos.

### Como evitam duplicação quando a conexão cai

Cada item tem um UUID criado no dispositivo. A criação remota procura a combinação de usuário e UUID e devolve o registro já existente. Essa estratégia protege a repetição de criação; atualizações têm controle por versão e podem retornar conflito.

### Qual versão vale quando dois aparelhos alteram o mesmo item

A API compara a versão enviada com a atual. Se divergir, retorna conflito e o aplicativo guarda as duas representações. O serviço já prevê adotar a versão remota ou manter um rascunho local; a jornada de escolha na interface e o fortalecimento da concorrência remota são passos de evolução.

### Os dados offline estão sempre atualizados

Não. Eles representam a última informação recebida ou registrada localmente. O projeto oferece continuidade de uso, com atualização posterior. Confirmar disponibilidade comercial exige uma regra própria de reserva; o cache não garante uma vaga em tempo real.

### O que significa prestador verificado

No protótipo, significa que o registro possui o estado de habilitação usado pelo feed público, atribuído automaticamente no cadastro atual. Não há prova de homologação humana. Definir critérios, responsáveis e evidências de verificação é uma decisão funcional ainda necessária.

### O turista consegue reservar e pagar

O escopo concluído enfatiza cadastro de oferta, controles operacionais e descoberta. As telas e rotas analisadas não fecham uma transação de reserva e pagamento do turista. Esses processos exigem novos requisitos, estados e tratamento de concorrência.

### Como comprovam o offline first

Pelo caminho de gravação local antes do envio, pela fila persistente, pelos testes de reabertura da base e reenvio e pela demonstração com a rede interrompida. A evidência fica mais forte quando complementada por ensaio com API real e dois dispositivos, distinguindo teste automatizado com serviço simulado de validação em campo.

### Qual é a contribuição acadêmica

A contribuição técnica é projetar e avaliar um fluxo que separa registro local, sincronização e descoberta pública para serviços comunitários. A contribuição empírica dependerá dos resultados coletados: compreensão dos usuários, recuperação de falhas, tempo de tarefa e adequação ao contexto de uso. Não é necessário afirmar que o projeto inventou o offline first para defender a aplicação fundamentada dessa abordagem.

## 12 Conclusão do parecer

O Banzeiro Tour apresenta uma estrutura tecnicamente coerente para estudar catálogos comunitários com continuidade local e compartilhamento posterior. A separação entre interface, repositórios, sincronização e API favorece a compreensão do sistema, e os mecanismos de autoria, UUID, fila, versão e projeção pública sustentam uma defesa técnica concreta.

Para a pré-banca, recomenda-se posicioná-lo como protótipo funcional com offline first implementado nos fluxos de dados dos catálogos, ainda em consolidação no acesso, na recuperação de interrupções e na experiência completa de sincronização. A demonstração mais convincente mostra o trabalho sendo salvo sem rede, sua publicação posterior e a consulta do conteúdo recebido por outro perfil.

A equipe deve dominar uma distinção: **salvo no aparelho, confirmado pelo servidor e recebido por outro aparelho são momentos diferentes**. Explicar essa sequência com precisão comunica tanto o propósito do produto quanto a principal decisão de engenharia do projeto.

## 13 Referências técnicas do próprio projeto

Os identificadores abaixo relacionam as explicações aos arquivos e componentes correspondentes. Os caminhos são relativos à raiz do repositório. O documento OpenSpec registra a intenção e o acompanhamento das mudanças; a implementação e os testes determinam o comportamento descrito neste parecer.

- **R1** — `README.md`, `pubspec.yaml`, `api/composer.json` e `api/config/database.php`: execução, dependências e configuração de persistência remota.
- **R2** — `lib/main.dart` e `lib/core/bootstrap/app_bootstrap.dart`: montagem da aplicação, serviços, restauração de perfil e tela inicial.
- **R3** — `lib/data/local/local_database.dart`: esquema local, caixas e migração de registros sem proprietário.
- **R4** — `lib/data/repositories/provider_catalog_repositories.dart` e `lib/data/repositories/offline_sync_repositories.dart`: acesso local, isolamento, fotos, fila, compensação de escrita e cursores.
- **R5** — `lib/domain/provider_catalog/models.dart`, `lib/domain/provider_catalog/catalog_validation.dart` e `lib/domain/offline_sync/offline_models.dart`: entidades, UUID, estados e validações.
- **R6** — `lib/core/services/sync_coordinator.dart`, `sync_dispatcher.dart`, `sync_puller.dart` e `catalog_conflict_resolver.dart`: ciclo, reenvio, recebimento e conflitos.
- **R7** — `lib/core/services/auth_session.dart`, `api_service.dart`, `remote_catalog_api.dart` e `lib/presentation/auth/session_transition.dart`: token, HTTP, autenticação e troca de conta.
- **R8** — `lib/core/services/sync_puller.dart` e `lib/data/repositories/offline_sync_repositories.dart`: preservação de alterações locais e cache público.
- **R9** — `api/routes/api.php`: contratos públicos e autenticados da API.
- **R10** — `api/app/Http/Controllers/Auth/RegisteredUserController.php`, `api/app/Http/Requests/RegisterUserRequest.php`, `api/app/Models/User.php`, `ProviderProfile.php` e `api/database/migrations/2026_10_28_184500_auto_verify_provider_profiles.php`: cadastro, papéis e verificação automática.
- **R11** — `api/app/Http/Controllers/Api/ProviderCatalogController.php`, `CatalogMediaController.php`, `api/app/Http/Requests/UpsertCatalogItemRequest.php`, `api/app/Policies/` e `api/database/migrations/2026_10_27_194735_create_remote_catalog_tables.php`: autorização, validação, identidade e mídia.
- **R12** — `api/app/Http/Controllers/Api/PublicExperienceController.php` e `api/app/Http/Resources/`: catálogo público, filtros, paginação e projeção de dados.
- **R13** — `lib/presentation/provider/state/provider_catalog_controller.dart`, `lib/presentation/provider/views/` e `lib/presentation/provider/widgets/provider_profile_identity.dart`: painéis, cadastro local, imagens e indicadores.
- **R14** — `lib/presentation/provider/views/catalog_forms/trail_form_page.dart`: cadastro de trilhas e mensagens do formulário.
- **R15** — `lib/presentation/experience/views/tourist_explore_page.dart` e `lib/presentation/dashboard/widgets/dashboard_widgets.dart`: leitura do cache, filtros locais, atualização, imagens e ações futuras.
- **R16** — `openspec/changes/offline-first-public-catalog/`, `add-offline-provider-catalogs/` e `auto-verify-provider-registrations/`: requisitos, decisões e tarefas das mudanças.
- **R17** — `test/data/local/`, `test/data/repositories/`, `test/core/services/` e `test/presentation/`: verificações de persistência, sincronização, autenticação e interface.
- **R18** — `test/integration/offline_first_isolated_profiles_test.dart`: persistência após reabertura e troca de informações entre bases isoladas com cliente remoto simulado.
- **R19** — `test/core/services/sync_dispatcher_test.dart` e `catalog_conflict_resolver_test.dart`: reenvio, snapshots e escolhas de reconciliação.
- **R20** — `api/tests/Feature/`, `api/tests/Unit/` e `api/phpunit.xml`: verificações da API e ambiente de testes.
