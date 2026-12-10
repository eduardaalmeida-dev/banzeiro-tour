# Spec Delta

## Purpose

Permitir que cada pessoa encerre a sessão do aplicativo e retorne à tela inicial, preservando o isolamento das contas e o trabalho offline ainda não sincronizado.

## ADDED Requirements

### Requirement: Ação de saída acessível em todos os perfis
O aplicativo SHALL oferecer “Sair da Conta” após o conteúdo principal dos painéis de barqueiro, guia, artesã e cozinheira. Para o turista, SHALL oferecer essa ação dentro de Meu Perfil. O botão SHALL permanecer alcançável por rolagem em telas pequenas e indicar processamento sem aceitar operações duplicadas.

#### Scenario: Prestador chega ao final do painel
- **WHEN** uma pessoa de qualquer um dos quatro perfis de prestador chega ao final do seu painel, com catálogo vazio ou preenchido
- **THEN** encontra o botão de saída sem precisar abrir um formulário de oferta

#### Scenario: Turista acessa o perfil
- **WHEN** o turista abre Meu Perfil pela navegação inferior
- **THEN** encontra “Sair da Conta” abaixo dos atalhos do perfil

### Requirement: Encerramento local independente de conectividade
O sistema SHALL concluir a saída removendo o token local utilizável, desativando a identidade e os dados privados em memória e retornando à tela inicial. A falta de rede SHALL não impedir essa operação. Uma falha de persistência local SHALL ser informada e impedir que o aplicativo declare sucesso enquanto a sessão continuar utilizável.

#### Scenario: Saída sem internet
- **WHEN** a pessoa solicita sair sem conexão
- **THEN** o aplicativo encerra a sessão local e mostra a tela inicial sem aguardar uma confirmação do servidor

#### Scenario: Armazenamento falha
- **WHEN** o aplicativo não consegue confirmar a remoção da credencial utilizável
- **THEN** informa a falha, permite tentar novamente e impede novas operações privadas durante a resolução

### Requirement: Navegação e reinício respeitam a saída
Depois da saída concluída, o sistema SHALL não restaurar a conta encerrada ao voltar, reiniciar o aplicativo ou retomar do segundo plano. O catálogo público salvo SHALL continuar acessível em modo de consulta sem ativar um perfil privado.

#### Scenario: Voltar e reabrir após logout
- **WHEN** a pessoa pressiona Voltar ou reabre o aplicativo depois de sair
- **THEN** permanece fora da área autenticada e não vê dados privados da conta encerrada

#### Scenario: Consulta pública após saída
- **WHEN** a pessoa abre o catálogo salvo pela tela inicial
- **THEN** consulta apenas dados públicos, sem recuperar identidade privada nem enviar operações pendentes

### Requirement: Revogação remota restrita ao token atual
Quando a rede permitir, o sistema SHALL tentar revogar apenas o token da sessão encerrada. Falha de rede ou token já inválido SHALL não desfazer a saída local. A tentativa SHALL usar a credencial capturada da sessão encerrada e nunca a de uma conta autenticada posteriormente.

#### Scenario: Conta possui duas sessões
- **WHEN** uma sessão solicita logout com token válido
- **THEN** o servidor invalida esse token e preserva os tokens das demais sessões

#### Scenario: Nova conta entra enquanto a revogação termina
- **WHEN** outra conta autentica antes de terminar a tentativa remota da saída anterior
- **THEN** a tentativa anterior não revoga nem remove a nova sessão

### Requirement: Trabalho pendente mantém autoria após a saída
O sistema SHALL preservar ofertas, imagens privadas e operações pendentes com seu proprietário original. Após iniciar a saída, SHALL impedir novos envios privados daquela sessão e impedir que respostas atrasadas reativem seu perfil. Somente uma nova autenticação do proprietário SHALL habilitar a retomada do seu trabalho pendente.

#### Scenario: Prestador sai com oferta pendente
- **WHEN** um prestador sai após cadastrar uma oferta offline com imagem
- **THEN** a oferta e a imagem continuam persistidas para ele e ficam invisíveis e não enviáveis por outra conta

#### Scenario: Resposta de sincronização chega após saída
- **WHEN** uma requisição iniciada antes da saída devolve perfil ou dados privados posteriormente
- **THEN** a resposta não reativa a conta nem altera os dados privados da nova sessão

#### Scenario: Dono autentica novamente
- **WHEN** o proprietário original entra novamente
- **THEN** seus dados pendentes voltam a ficar acessíveis e podem retomar a sincronização normal
