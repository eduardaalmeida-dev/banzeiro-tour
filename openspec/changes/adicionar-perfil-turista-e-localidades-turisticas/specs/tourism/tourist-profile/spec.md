# Spec Delta

## Purpose

Apresentar a identidade real do turista e um resumo confiável do que ele pode consultar, com navegação para o catálogo e saída da conta na tela de perfil.

## ADDED Requirements

### Requirement: Perfil turístico baseado na identidade autenticada
Meu Perfil SHALL exibir o nome real da conta turista, cabeçalho “Perfil”, ícone de ondas em círculo verde, cartões de indicadores, atalhos e botão de saída conforme a referência visual. SHALL usar a última identidade válida da sessão offline e SHALL não apresentar selo Cadastur ou nome demonstrativo sem dados que os sustentem.

#### Scenario: Turista abre Perfil
- **WHEN** um turista autenticado seleciona Perfil
- **THEN** vê seu próprio nome e os elementos da referência, com Perfil marcado como aba ativa

#### Scenario: Perfil sem comprovação Cadastur
- **WHEN** a conta não possui informação específica de comprovação Cadastur
- **THEN** a tela não exibe “Cadastur Verificado”, mesmo que exista outro estado de verificação no sistema

#### Scenario: Identidade temporariamente indisponível
- **WHEN** não há identidade válida da sessão para exibir
- **THEN** a tela apresenta carregamento ou falha com nova tentativa, sem usar o nome de outra conta ou identidade fictícia

### Requirement: Indicadores representam fontes existentes
Os cartões SHALL manter as categorias Vouchers, Selos e Experiências. Vouchers e Selos SHALL mostrar indisponibilidade, sem interpretar ausência de integração como quantidade zero. Experiências SHALL contar ofertas públicas únicas salvas no filtro geográfico atual, com rótulo “Experiências disponíveis” e indicação de que a contagem se refere ao catálogo baixado.

#### Scenario: Vouchers e selos ainda não implantados
- **WHEN** o perfil é exibido antes da integração desses domínios
- **THEN** os dois cartões mostram “—” e indicação “Em breve”, sem números demonstrativos nem requisições a endpoints inexistentes

#### Scenario: Quantidade de experiências na localidade
- **WHEN** há três ofertas públicas únicas salvas para a localidade selecionada, independentemente da busca textual ou categoria ativa em Explorar
- **THEN** o cartão mostra três experiências disponíveis no catálogo salvo, sem apresentar a contagem como experiências realizadas

#### Scenario: Catálogo vazio e falha de leitura
- **WHEN** a leitura local válida retorna catálogo vazio
- **THEN** o contador mostra zero; se a leitura falhar, apresenta indisponibilidade e nova tentativa, sem converter erro em zero

### Requirement: Atalhos informam disponibilidade real
Meu Perfil SHALL oferecer “Meu Passaporte Verde” e “Meus Vouchers”. Enquanto as respectivas funções não existirem, seus atalhos e abas inferiores SHALL explicar a indisponibilidade sem criar documentos, selos, vouchers ou transações simuladas.

#### Scenario: Turista toca em um atalho futuro
- **WHEN** o turista toca em Passaporte Verde ou Vouchers sem a função implantada
- **THEN** recebe aviso compreensível e continua no contexto da navegação atual

### Requirement: Navegação preserva o contexto turístico
A navegação entre Explorar e Perfil SHALL preservar localidade, busca, categoria, páginas baixadas e posição da lista. Voltar do detalhe SHALL conservar esse mesmo contexto. O modo público de consulta sem autenticação SHALL não liberar Meu Perfil privado.

#### Scenario: Alternância de abas
- **WHEN** o turista filtra uma localidade, busca e categoria, abre Perfil e retorna a Explorar
- **THEN** encontra sua seleção, os resultados e a posição da lista preservados

#### Scenario: Saída pelo perfil
- **WHEN** o turista aciona “Sair da Conta”
- **THEN** usa o fluxo compartilhado de encerramento de sessão e retorna à tela inicial sem conseguir voltar ao perfil autenticado

### Requirement: Perfil acessível em telas pequenas
A tela SHALL permitir alcançar todos os elementos com rolagem e respeitar a área segura e a ampliação de texto. O botão de saída e a navegação inferior SHALL permanecer utilizáveis sem sobrepor ou ocultar conteúdo.

#### Scenario: Nome longo e fonte ampliada
- **WHEN** a pessoa usa uma tela estreita, tem nome longo e aumenta o tamanho do texto
- **THEN** os dados e ações continuam legíveis e acessíveis sem estouro de layout
