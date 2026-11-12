# Design

## Context

Ver `proposal.md` para a motivação. O README existente contém instruções de login úteis, mas não apresenta o contexto do artigo. O modelo completo foi colado pelo usuário após a consulta do conteúdo público do Claude ser bloqueada; o texto fornecido na conversa é a referência de estrutura e elimina a dependência de acessar aquela página.

O artigo corrigido possui 24 páginas. A introdução e a fundamentação apresentam turismo de base comunitária, visibilidade dos trabalhadores, conectividade limitada e ODS 8. As páginas 11 e 12 definem RF01 a RF05 como requisitos planejados; as páginas 16 e 17 descrevem a arquitetura pretendida; as páginas 17 a 22 apresentam a prototipação e deixam a validação definitiva para etapas posteriores. O pedido atual não solicita transcrever a tabela de requisitos para o README.

Fonte local de consulta: `C:/Users/eduar/Downloads/Artigo - Banzeiro Tour (CORRIGIDO).pdf`. Esse caminho serve apenas à execução da mudança; não deve ser publicado como link no README do GitHub. Referência original do modelo: `https://claude.ai/public/artifacts/6159f074-bb3a-4e33-be66-c89ffb7e1444`; a tabela abaixo registra sua adaptação a partir do Markdown fornecido pelo usuário.

A árvore de trabalho já contém implementações e alterações do usuário. Elas são evidências do estado observado, não autorização para modificá-las nem comprovação de entrega integral dos requisitos acadêmicos.

## Goals / Non-Goals

**Goals:**

- Traduzir a apresentação acadêmica em um README de GitHub legível, seguindo o formato visual e a ordem do modelo fornecido.
- Usar vocabulário explícito para proposta, protótipo e base técnica em desenvolvimento, permitindo futuras atualizações pontuais.
- Preservar instruções úteis de execução e verificação com caminhos reais.

**Non-Goals:**

- Alterar o artigo, corrigir divergências por meio de mudanças no código ou certificar que todos os fluxos funcionam.
- Formalizar, implementar ou dar aceite a requisitos funcionais nesta versão documental.
- Criar uma licença, extrair/publicar o PDF, criar screenshots, gerar GIF, publicar uma demo ou abrir contribuições em nome do usuário.

## Decisions

### 1. Usar o modelo como estrutura e substituir todos os exemplos

O documento usará Markdown e HTML simples aceitos no GitHub, com cabeçalho e rodapé centralizados, emojis nos títulos, separadores e blocos de comandos identificados por linguagem. Não dependerá de CSS, JavaScript ou serviços de placeholder.

| Posição do modelo | Adaptação definida |
| --- | --- |
| Título e cabeçalho | `Banzeiro Tour`; logo `assets/logo-light.jpg` com texto alternativo; descrição sobre ecoturismo e serviços locais na Amazônia; indicação de projeto acadêmico em desenvolvimento e primeira versão da documentação |
| Badges e atalhos | Estado em desenvolvimento, tecnologias efetivas, stars e forks de `eduardaalmeida-dev/banzeiro-tour`; links para issues; sem badge MIT, métricas de testes, release ou demo sem evidência |
| Sobre o Projeto | Problema da invisibilidade digital e conexão instável, proposta comunitária, público-alvo, ODS 8 e evolução gradual |
| Principais Funcionalidades | Dentro de Sobre: apresentar os recursos como previstos/em desenvolvimento; mencionar perfis, catálogo, acesso a dados locais e Passaporte Verde com seu estado; sem checklist de requisitos entregues |
| Demonstração | Manter subtítulos Screenshots e GIF Demonstrativo; avisos textuais de material ainda não disponibilizado, sem tags de imagem apontando para arquivos inexistentes |
| Tecnologias Utilizadas | Frontend móvel Flutter/Dart; backend PHP/Laravel/Sanctum; persistência Hive CE e configuração relacional; ferramentas realmente observadas, sem copiar React/Node/MongoDB do modelo |
| Começando | Pré-requisitos e instalação próprios do repositório, execução da API e aplicativo em terminais separados, configuração por `API_BASE_URL` |
| Como Usar | Percurso descritivo de cadastro/login e telas de turista/prestador; limites da versão e necessidade de rede para autenticação; sem exemplo JavaScript de biblioteca fictícia |
| Estrutura de Pastas | Árvore breve com `lib/core`, `lib/domain`, `lib/data`, `lib/presentation`, `api`, `assets`, `docs`, `test`, `openspec` e `prototype/bolt-react`; identificar o último como protótipo separado |
| Testes | `flutter analyze`, `flutter test` e `php artisan test` em seus diretórios; comandos disponíveis, sem afirmar execução, cobertura ou aprovação nesta mudança |
| Contribuindo | Orientação simples de fork, branch e pull request, acompanhada de verificação; não incluir link para `CONTRIBUTING.md` inexistente |
| Licença | Informar que ainda não existe licença própria definida na raiz; licença do framework/dependências não licencia automaticamente todo o projeto |
| Autor(es) | Leonardo Felipe Nascimento Pucu e Maria Eduarda Almeida Costa, conforme artigo; GitHub confirmado de Eduarda; sem inventar outros perfis, LinkedIn ou reproduzir e-mails/matrículas |
| Agradecimentos | CEUNI-FAMETRO e orientação de Luana Magalhães Leal, conforme artigo; sem alegar parceria institucional com órgãos citados na fundamentação |
| Rodapé | Convite a acompanhar a evolução do projeto e atribuição aos autores; sem apresentar versão de produção |

Alternativa descartada: copiar literalmente o modelo, pois criaria tecnologias, licença, arquivos e links incorretos. A estrutura permanece reconhecível, com substituições baseadas em evidências.

### 2. Separar o propósito acadêmico das evidências de implementação

O artigo orienta a descrição do problema, dos objetivos, do público e dos recursos previstos. O código e os manifestos orientam comandos e estado técnico. Nenhuma fonte será usada para atribuir à outra um grau de conclusão que ela não demonstra.

| Tema | Artigo / proposta | Estado técnico observado e tratamento no README |
| --- | --- | --- |
| Prestadores | Cadastro e verificação antes da publicação, RF01 | O controller atual grava `verified: true`; não descrever homologação manual implementada nem considerar RF01 integralmente entregue |
| Busca | Modalidade, localidade fluvial e idioma, RF02 | Existe exploração de catálogo; não equiparar filtros parciais à conclusão de RF02 |
| Reservas, voucher, pagamentos e avaliações | RF03 a RF05 e protótipo | Apresentar como previstos; rotas atuais não comprovam contratação/pagamento/avaliação operacionais, e há ações com mensagem de disponibilidade futura |
| Passaporte Verde Comunitário | Missões culturais e ambientais, progressão educativa | Recurso proposto/prototipado, não gamificação concluída |
| Mapas e rotas offline | Objetivo associado à conectividade limitada | Não prometer navegação offline implementada com base apenas no cache dos catálogos |
| Persistência central | PostgreSQL definido no artigo | O backend oferece configuração `pgsql`, mas `api/.env.example` e `api/config/database.php` usam SQLite como padrão; explicar PostgreSQL previsto e configuração local atual |
| Persistência móvel | SQLite e Hive considerados | `LocalDatabase` usa Hive CE; não afirmar SQLite embarcado na aplicação atual |
| Offline-first | Dados previamente disponíveis e operações sincronizadas depois | Há Hive, fila e serviços de sincronização; login/cadastro requerem API e a tela inicial continua sendo LoginView; evitar promessa de uso integral sem internet após reabrir o app |
| Validação | Pesquisa exploratória com 11 participantes e testes planejados | Não chamar a percepção sobre a ideia de validação final de usabilidade ou eficácia comprovada |

Alternativa descartada: retirar todo o contexto futuro para descrever apenas o código atual. Isso deixaria de representar a proposta do artigo. Recursos futuros podem aparecer desde que seu estado seja claro.

### 3. Manter instruções executáveis e proporcionais à primeira versão

O fluxo de instalação usará o clone real `https://github.com/eduardaalmeida-dev/banzeiro-tour.git`, pasta `banzeiro-tour`, dependências Flutter via `flutter pub get` e dependências da API via `composer install`. Explicar a cópia de `api/.env.example` para `api/.env`, a geração da chave e a preparação de um banco de desenvolvimento novo antes de `php artisan migrate --seed`. Para SQLite, explicar a criação do arquivo quando necessário sem sobrescrever bases existentes.

As instruções conservarão os endereços já definidos: API em `127.0.0.1:8000`, emulador Android em `10.0.2.2:8000/api`, override com `flutter run --dart-define=API_BASE_URL=...` e `--host=0.0.0.0` apenas para uso local com dispositivo físico. A conta `test@example.com` / `password` será identificada como dado do seeder de desenvolvimento. Não instalar Node como pré-requisito do aplicativo móvel nem executar o protótipo React como se fosse o app principal.

Referenciar versões compatíveis com os manifestos e requisitos efetivamente resolvidos, sem inventar um mínimo de Flutter não declarado. O `pubspec.yaml` exige Dart `^3.13.5`; o manifesto da API declara PHP `^8.3`, Laravel `^13.17` e Sanctum `^4.3`, mas isso não certifica todas as combinações de ambiente. Não adicionar badge de versão estável só porque o pacote contém `1.0.0+1`.

Alternativa descartada: copiar os comandos npm do modelo ou exigir PostgreSQL sem explicar a configuração local fornecida. Os comandos devem corresponder ao caminho de execução existente.

### 4. Fazer revisão documental sem mutações de ambiente

Na aplicação, revisar Markdown, títulos, links internos, imagens e correspondência com as fontes. Conferir visualização renderizada de Markdown quando disponível. Não executar migrações, seeders, instalação de dependências ou servidores apenas para revisar comandos documentados. Não é necessário rodar testes de aplicação para uma alteração exclusiva no README; não publicar resultados de testes que não foram executados.

## Risks / Trade-offs

- [Artigo e código representam etapas diferentes] -> Usar o artigo para intenção e o repositório para implementação; explicar as divergências acima com linguagem breve e explícita.
- [Seção de funcionalidades parecer um aceite de RF01 a RF05] -> Indicar planejamento/desenvolvimento no próprio bloco e adiar a tabela formal de requisitos para revisões futuras.
- [Formato com mídia ausente parecer quebrado] -> Preservar as seções do modelo com avisos textuais e usar somente o logo existente.
- [Modelo induzir atribuição MIT ou perfis fictícios] -> Manter Licença como pendente e atribuir autoria apenas com dados confirmados.
- [Documentação envelhecer durante o desenvolvimento] -> Concentrar estado atual e recursos previstos em blocos curtos que possam ser atualizados sem reescrever todo o README.
- [Alterações preexistentes serem atingidas] -> Limitar a implementação ao README da raiz e conferir o diff final; não reformatar nem reverter outros arquivos.

## Migration Plan

Aplicar a reescrita apenas após solicitação de aplicação desta mudança, revisar as evidências e a renderização e entregar o diff para revisão. Não há migração de dados ou implantação. Caso seja necessário desfazer, reverter somente o diff desta edição do README, preservando alterações anteriores do usuário.
