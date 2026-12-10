# Resultado da implementação

Verificação concluída em 10/12/2026.

## Comportamento entregue

- Saída compartilhada nos quatro painéis de prestadores e em Meu Perfil do turista, com retorno à `LoginView` e limpeza da pilha. O encerramento local funciona offline, preserva ofertas/mídia/fila por proprietário e impede reativação por respostas antigas. Quando possível, a API revoga apenas o token capturado dessa sessão.
- Meu Perfil usa a identidade da conta e o contador de experiências públicas únicas no catálogo salvo da localidade escolhida. Vouchers e selos exibem `—` e “Em breve”; os atalhos informam sua indisponibilidade. Não há números, histórico ou verificação Cadastur simulados.
- Catálogo compartilhado com 39 localidades: 28 municípios e 11 comunidades do Amazonas. O manifesto inclui hierarquia, IDs estáveis, fontes e data da pesquisa; API e asset embarcado têm o mesmo conteúdo.
- Select pesquisável obrigatório nos quatro cadastros, sem criação por texto livre. O cabeçalho Explorar consulta a mesma base; município inclui suas comunidades. Busca, categoria, paginação e cache respeitam o filtro por ID.
- Migrações aditivas na API e Hive 3 → 4, preservando o contrato e as filas legadas. Preferência de localidade isolada por conta e consulta pública disponível após saída.

## Validação executada

| Comando | Resultado |
| --- | --- |
| `flutter test --no-pub --reporter expanded` | 177 testes aprovados; 1 teste opt-in de API real ignorado nesta execução geral. |
| `flutter test --no-pub test/integration/localities_live_api_test.dart --dart-define=LIVE_API_BASE_URL=http://127.0.0.1:8002/api --reporter expanded` | Aprovado, usando API real e SQLite isolado de revisão. |
| `flutter test --no-pub test/presentation/home/views/tourist_profile_visual_review_test.dart --reporter expanded` | Aprovado após a revisão final, incluindo capturas do perfil e seletor com texto ampliado. |
| `flutter analyze --no-pub` | Nenhum problema encontrado. |
| `php artisan test --compact` (em `api/`) | 72 testes aprovados, 913 asserções. |
| `vendor\bin\pint.bat --dirty --format agent` (em `api/`) | Aprovado. |
| `openspec.cmd validate adicionar-perfil-turista-e-localidades-turisticas --strict` | Mudança válida. |
| `git diff --check` | Sem erros de whitespace; apenas avisos da configuração de finais de linha do Windows. |

O ensaio HTTP real criou ofertas nas quatro categorias com capa e localidade, gravou offline, reabriu o armazenamento, sincronizou os cadastros e imagens, consultou o catálogo turístico por comunidade e município e confirmou o cache offline. Também confirmou a revogação das cinco sessões. Os dados desse ensaio ficaram no SQLite de revisão (`.dart_tool/locality-review.sqlite`), separado do PostgreSQL de desenvolvimento.

Os testes de serviços/widgets cobrem a saída dos cinco perfis, ausência de rede, operações atrasadas, falhas de armazenamento, isolamento entre contas, reentrada do proprietário com fila preservada, formulários, seleção histórica inativa, paginação e regressões de enriquecimento de ofertas. O teste de horário da projeção pública usa relógio fixo para não depender da data real de execução.

## Banco de desenvolvimento

As duas novas migrações e o `LocalitySeeder` foram aplicados com sucesso no PostgreSQL local configurado. Foi criado previamente o backup privado `api/storage/app/private/backups/pre-localities-20261210-144108.json`.

A carga contém 39 localidades. O comando `php artisan app:backfill-catalog-localities`, executado em modo de simulação, encontrou **0 vínculos inequívocos e 4 pendências**. As quatro trilhas existentes foram preservadas sem alteração do texto anterior e sem inferência automática de localidade. Elas continuam disponíveis na consulta geral; para aparecerem em um filtro geográfico, seu prestador deve editá-las e selecionar a localidade correta.

O backfill só grava com `--write` e aceita correspondências qualificadas inequívocas. Não foi executado com escrita sobre essas pendências.

## Revisão visual e limites da verificação

Foram geradas e inspecionadas as imagens:

- `output/review/tourist-profile.png`: perfil em 360 × 800.
- `output/review/tourist-profile-large-text.png`: perfil em 320 × 640, escala de texto 1,6, com saída alcançável por rolagem.
- `output/review/locality-selector-normal.png`: busca de comunidades do Tupé em 320 × 640.
- `output/review/locality-selector-large-text.png`: mesma seleção com escala 1,6, título ajustado em linhas e opções acessíveis por rolagem.

O perfil conserva a composição da referência: avatar de ondas, cartões, atalhos, saída e navegação inferior. Os indicadores futuros são explicitamente indisponíveis; com texto ampliado, os cartões ficam empilhados para preservar a leitura. Os testes não detectaram overflow e verificaram as ações alcançáveis.

A automação de navegador não pôde iniciar devido a erro do ambiente ao carregar os arquivos do kernel. Não foi realizado ensaio manual de navegador ou dispositivo físico; as evidências visuais são do renderizador de widgets Flutter, complementadas pelo ensaio HTTP real. Nenhuma publicação, instalação no dispositivo ou arquivamento OpenSpec foi realizado.

Ao consolidar as specs, reconciliar a evolução do select com o delta de `provider/offer-presentation` da mudança de enriquecimento, conforme registrado em `tasks.md`.
