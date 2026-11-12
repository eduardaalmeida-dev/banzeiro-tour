# Spec Delta

## Purpose

Disponibiliza dados confiáveis do perfil autenticado aos painéis pós-login e
preserva a última versão conhecida quando o dispositivo estiver sem rede.

## ADDED Requirements

### Requirement: Leitura do perfil autenticado
O sistema SHALL disponibilizar ao aplicativo uma representação do perfil da
conta autenticada contendo identificador, nome, e-mail, tipo de perfil e
estado de verificação, além dos dados de apresentação permitidos para aquele
tipo de perfil.

#### Scenario: Prestador consulta o próprio perfil
- **WHEN** um barqueiro, guia, artesã ou cozinheira consulta o perfil da sessão
- **THEN** o sistema retorna os dados de apresentação do próprio perfil sem expor campos privados de outra conta

#### Scenario: Turista consulta o próprio perfil
- **WHEN** um turista consulta o perfil da sessão
- **THEN** o sistema retorna sua identidade e os dados de perfil permitidos para uso na experiência autenticada

### Requirement: Painel identifica a pessoa autenticada
O sistema SHALL apresentar nos painéis de prestador o nome e os dados de
apresentação do perfil autenticado, em vez de identidade ou estabelecimento de
demonstração fixos.

#### Scenario: Guia abre o próprio painel
- **WHEN** uma conta de guia abre sua área inicial
- **THEN** o cabeçalho identifica o guia autenticado e não exibe o nome demonstrativo de outro prestador

#### Scenario: Troca de conta no mesmo dispositivo
- **WHEN** uma pessoa autentica uma conta depois de outra conta ter usado o aplicativo
- **THEN** o token retornado, o perfil ativo e o escopo do catálogo passam a pertencer imediatamente à nova conta antes de abrir o painel
- **AND THEN** nenhum nome, item privado ou operação pendente da conta anterior é exibido ou enviado pela nova sessão

#### Scenario: Prestador pendente abre o painel
- **WHEN** um prestador com verificação pendente abre sua área inicial
- **THEN** o painel apresenta a situação pendente de forma compreensível sem impedir a consulta aos seus dados locais

### Requirement: Perfil permanece disponível offline
O sistema SHALL manter localmente a última representação válida do perfil
autenticado e SHALL apresentá-la quando a rede estiver indisponível, indicando
quando a informação não puder ser atualizada.

#### Scenario: Reabertura sem rede
- **WHEN** a pessoa reabre o aplicativo sem rede após o perfil ter sido obtido
- **THEN** o sistema exibe a última versão local do perfil e informa que ela pode estar desatualizada

#### Scenario: Atualização posterior do perfil
- **WHEN** a conectividade retorna e uma versão mais recente do perfil é obtida
- **THEN** o sistema substitui o cache local e reflete os dados atualizados nos painéis
