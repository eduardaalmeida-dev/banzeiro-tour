# Tasks

Somente planejamento foi produzido. Todas as caixas abaixo representam trabalho futuro. Critérios AC03/AC05/AC09/ACOFF referem-se à matriz de `design.md`; as cinco specs definem os cenários de aceitação.

## 1. Base aditiva e comandos recuperáveis

Pré-requisito para os demais grupos. Reaproveitar a fonte atual, inclusive alterações ainda não versionadas; não reimplementar catálogos, imagens, localidades ou logout.

- [ ] 1.1 Preparar fixtures de atualização a partir do schema Hive 4 e banco populado, com contas distintas, ofertas das quatro categorias, capas, localidades e filas anteriores pendentes; verificar inventário de IDs, bytes e payloads preservado antes/depois das migrações em testes isolados (ACOFF-1/2).
- [ ] 1.2 Criar recibos de operação e registro de alterações privadas por sequência/conta, com unicidade ator/UUID e hash de payload, incorporados às transações de domínio; verificar replay concorrente da mesma chave, payload divergente e autorização antes de devolver recibo com testes de API.
- [ ] 1.3 Adicionar Hive 5 e `tourism_outbox` tipada sem converter a fila de catálogo/mídia; estender journal `tourism_intent:` e recuperação antes da UI. Verificar interrupções em cada checkpoint e estado `syncing` após reinício com testes de persistência em diretório temporário.
- [ ] 1.4 Adicionar cliente remoto e dispatcher de turismo ao `SyncCoordinator`/bootstrap, reutilizando geração de sessão, tentativa manual e retomada; verificar backoff, 401, erros terminais, comando desconhecido e dependências com testes dirigidos, sem passar pelo fallback de catálogo de barco (ACOFF-2).
- [ ] 1.5 Implementar base de `GET /api/me/tourism-changes` com autorização, cursor estável, página reaplicável e persistência antes do cursor; verificar página interrompida, resposta antiga, partições por conta e leitura pública sem privados. Adicionar projeções de cada domínio nos grupos seguintes.
- [ ] 1.6 Documentar em `api/README.md` o envelope de comando/erros/recibos e em `README.md` operações offline suportadas e limites; verificar exemplos contra os testes de contrato e deixar explícito que conexão aparente não confirma negócio.

## 2. RF03 — Sessões e disponibilidade por categoria

Depende do grupo 1; ainda não emite voucher.

- [ ] 2.1 Criar modelo, factory e migração aditiva de sessões, FKs exclusivas para barco/trilha/refeição, limites/unidades, fuso, versão e índices; verificar rejeição de intervalos/capacidades inválidos e preservação de catálogo legado com testes de schema e migração.
- [ ] 2.2 Implementar rotas de agenda privada/criação/edição e policies do dono por categoria; verificar turista, prestador alheio, tipo errado, oferta não elegível e datas no fuso da experiência com testes de autorização/validação (AC03-1).
- [ ] 2.3 Serializar abertura/edição para impedir sobreposição de sessões de guia/barqueiro, inclusive entre ofertas distintas, preservando semântica de janelas de refeições; verificar duas criações simultâneas em processos e SQLite compartilhado e no banco alvo definido para implantação.
- [ ] 2.4 Expor sessões públicas com capacidade restante e horário do servidor, sem titulares privados; implementar cache de sessões recebidas e distinção entre agenda ausente e rede indisponível. Verificar API paginada e leitura local após reinício sem gerar datas de textos legados.
- [ ] 2.5 Adicionar gestão online de sessões aos painéis existentes e separar agenda real dos contadores manuais; verificar criação/fechamento e inacessibilidade offline em testes de widget, preservando edição de ofertas, capas e seletor de localidades.
- [ ] 2.6 Documentar categorias suportadas, assentos/pessoas/porções, ausência de reserva de artesanato e regras de alteração; verificar exemplos do contrato em testes e que `current_booked`, `reserved_portions` e `quantity` anteriores não são reinterpretados (AC03-1).

## 3. RF03 — Solicitação, retenção e cancelamento

Depende dos grupos 1-2. Confirmação é entregue no grupo 4.

- [ ] 3.1 Criar reservas/transições com snapshots, quantidades por categoria, UUIDs, versão, prazo e unicidade condicional do titular/sessão; verificar grupos, identidade derivada, rejeição de sessão/oferta incompatível e nova solicitação após estado liberado com testes de modelo/API.
- [ ] 3.2 Implementar solicitação e disponibilidade transacionais com retenção até `min(criação+24h, início)`, aquisição de escritor antes de decisões em SQLite e bloqueio apropriado no banco alvo; verificar corrida pela última unidade, duas solicitações do mesmo titular e dois replays simultâneos com processos reais (AC03-1/2).
- [ ] 3.3 Implementar expiração lazy e rotina periódica idempotente, usando relógio controlado nos testes; verificar prazos exatos, rotina não executada, pedido offline recebido tarde e capacidade reutilizada sem liberação dupla.
- [ ] 3.4 Implementar leitura privada/listagem de reservas, cancelamento de `requested`, autorização e versões; verificar outro turista/prestador, cancelamento repetido e corrida com expiração sem vazar canônico de terceiros.
- [ ] 3.5 Conectar `onSchedule` no detalhe a seleção real de sessão/participantes/porções e resumo da oferta; persistir solicitação offline antes do envio e distinguir pendente de envio de `requested`. Verificar widgets das três categorias, artesanato sem formulário de vagas e visitante sem acesso privado (AC03-1, ACOFF-1).
- [ ] 3.6 Adicionar lista de solicitações/reservas do titular e painel de pedidos do dono, com falhas revisáveis e dependência solicitar → cancelar; verificar reinício, reenvio após commit sem resposta, perda de rede e preservação de busca/localidade/categoria/rolagem.
- [ ] 3.7 Documentar no contrato da API a máquina de estados até solicitação/expiração/cancelamento e a alocação por sessão; verificar exemplos de 201/200/409/422 contra testes e confirmar ausência de condição de pagamento (AC03-2).

## 4. RF03 — Decisão do prestador e voucher

Depende do grupo 3; entrega confirmação/voucher antes da realização.

- [ ] 4.1 Criar voucher 1:1 e migração com código aleatório único, hash/código recuperável cifrado, estados e datas; verificar unicidade, ausência de documento para pedido não confirmado e ausência de código em projeções públicas/logs (AC03-2/3).
- [ ] 4.2 Implementar confirmação online atômica com emissão e recusa online com liberação, sempre pelo dono e antes do prazo; verificar repetição, confirmação/expiração concorrentes, falha durante emissão e retenção não consumida duas vezes.
- [ ] 4.3 Completar cancelamento de confirmada antes do início, motivo obrigatório do dono, revogação e liberação atômicas; verificar limite temporal, nova tentativa, permissão de titular/dono e impossibilidade de reutilizar QR revogado (AC03-2/3).
- [ ] 4.4 Implementar consulta privada de vouchers e projeções no feed do titular/responsável; verificar ID conhecido por terceiro, lista vazia, primeira carga ausente e documento recebido novamente em outra instalação sem duplicação.
- [ ] 4.5 Selecionar geração/leitura de QR compatível com as plataformas e regras de dependências do projeto, mantendo formato opaco e código manual; verificar QR/código do mesmo voucher, câmera indisponível e conteúdo sem PII/credenciais. Nenhuma alteração de dependência precede a decisão exigida pelas regras aplicáveis.
- [ ] 4.6 Ativar Meus Vouchers, detalhe do documento, ações de confirmação/recusa nos painéis e indicador real de vouchers `issued` no perfil; verificar consulta offline após reinício, aviso de última sincronização, fonte ampliada e nenhuma alteração do contador de experiências disponíveis.
- [ ] 4.7 Documentar emissão, estados do voucher, cancelamento e leitura offline em README/API; verificar contrato com exemplos reais de teste e explicação de que consulta local não garante validade atual.

## 5. RF03 — Consumo único e realização

Depende do grupo 4; pré-requisito de elegibilidade para grupos 6-7.

- [ ] 5.1 Implementar inspeção online sem mutação e consumo autenticado do dono na janela `[início, fim+2h)`, com voucher/reserva bloqueados e `issued/confirmed → used/in_progress` atômicos; verificar antes/depois/limites da janela, outro guia e duas leituras concorrentes com processos reais (AC03-3).
- [ ] 5.2 Implementar expiração de voucher não usado e `no_show`, sem conclusão nem liberação histórica; verificar passagem do relógio, corrida com consumo e estado final irreativável em testes de API.
- [ ] 5.3 Criar realização única durável e endpoint de conclusão pelo dono após fim, com `occurred_at` válido e transição `in_progress → completed`; verificar tentativa pelo turista, sem check-in, antes do fim, replay e atestado tardio com testes de estado/autorização (AC03-4).
- [ ] 5.4 Conectar scanner/código manual à inspeção/consumo e conclusão no painel, bloqueando consumo sem rede; permitir atestado de conclusão offline como pendência. Verificar timeout após commit, recuperação do UUID original, proibição de entrada local aceita e falta de elegibilidade até reconciliação.
- [ ] 5.5 Adicionar realizações e estados de voucher/reserva ao feed, com recuperação dos eventos duráveis pendentes para consumidores de missões; verificar reinício entre conclusão e processamento, versão antiga ignorada e isolamento na troca de conta.
- [ ] 5.6 Documentar a diferença entre check-in e realização e a limitação de validação offline; verificar README e textos das telas contra cenários de uso duplicado e cancelamento/consumo concorrentes (AC03-3/4).

## 6. RF05 — Avaliações e reputação real

Depende do grupo 5 e da sincronização do grupo 1.

- [ ] 6.1 Criar avaliação única por reserva, inclusive tombstone, e UUID público aditivo de prestador com backfill seguro; verificar relações derivadas, migração populada, escala inteira 1..5 e comentário 1..2000 com testes de schema/API.
- [ ] 6.2 Implementar criação por titular de `completed`, edição/exclusão versionadas pelo autor e exclusão terminal; verificar todos os estados inelegíveis, dono da oferta sem poder editar, duas criações concorrentes, replay e republicação após exclusão (AC05-1/2).
- [ ] 6.3 Expor listagens públicas por oferta/prestador e agregados consistentes, com primeiro nome e campos mínimos; verificar média/contagem após criação/edição/exclusão, paginação, comentário como texto e nenhuma PII/voucher/agenda privada na projeção.
- [ ] 6.4 Adicionar repositórios/cache/feed de avaliações e operações offline com rascunho separado, tombstones e conflito de versão; verificar interrupção/reinício, exclusão em outro aparelho, resposta antiga e agregado público não alterado por intenção local.
- [ ] 6.5 Integrar formulário à participação concluída e avaliações reais ao detalhe/consulta do prestador, com vazio honesto e data do cache; verificar widgets com erro de elegibilidade, zero real versus falta de dados, edição/exclusão e texto ampliado.
- [ ] 6.6 Documentar escala, autoria pública, elegibilidade, unicidade e política de edição/exclusão na API e README; verificar exemplos com testes e substituir qualquer nota demonstrativa apenas onde o fluxo real é integrado (AC05-1/2).

## 7. RF09 — Missões, selos e Passaporte

Depende do grupo 5 para eventos confiáveis. Pode ser desenvolvido após o grupo 6 sem alterar sua semântica.

- [ ] 7.1 Criar missões, claims, grants e projeção de Passaporte com índices de unicidade e seed idempotente das quatro missões sugeridas; verificar descrição/objetivo/critério/prova e papéis de cada missão, sem criar selos fictícios em contas existentes (AC09-1).
- [ ] 7.2 Implementar concessão automática de Encontro somente a partir da realização durável, com retomada e processamento idempotente; verificar repetição, duas conclusões simultâneas, falha antes/depois do grant e ausência de concessão por pagamento/check-in/GPS (AC09-1/2).
- [ ] 7.3 Implementar claims de Memórias/Cuidado vinculados à reserva concluída e Saberes por oferta educativa contextual, inclusive artesanato sem compra/reserva; verificar relato, papel/contexto válido, oferta alheia, missão inativa e proibição de coordenadas simuladas como evidência.
- [ ] 7.4 Implementar consulta/decisão de claims somente pelo titular e responsável permitido, rejeição com motivo, unicidade de pendente e aprovação+grant atômicos; verificar outro guia, autoatestado, UUIDs novos, aprovações simultâneas e nova tentativa após rejeição.
- [ ] 7.5 Implementar progressão Início/Aprendiz/Parceiro por missões distintas e recuperação a partir dos grants, preservando versões/conquistas inativas; verificar limiares 0/1/2/3/4 e que somente uma missão automática não alcança o nível mais alto.
- [ ] 7.6 Adicionar cache privado de Passaporte/claims/grants, catálogo público de missões e operações de envio de evidência/atestado; verificar pendência sem selo, reconciliação em outro aparelho, retorno após reinício e 403/409 sem repetição infinita.
- [ ] 7.7 Ativar página/aba/atalho Passaporte, indicador real de Selos e “Liberar Selo” do guia, com listas restritas equivalentes nos demais papéis pertinentes; verificar claims próprios, carregamento/vazio, objetivos, última sync e manutenção da navegação do turista (AC09-2/3).
- [ ] 7.8 Documentar que catálogo, nomes e níveis são propostas desta entrega, com provas e limites de cada missão; entregar textos compartilháveis para revisão comunitária antes da ativação em campo e verificar que nenhum fluxo exige compra, recompensa financeira ou saber reservado.

## 8. Integração, atualização e ensaio com API real

Depende dos grupos 1-7. Estes testes complementam os testes de cada domínio; não os substituem. Registrar resultados obtidos, sem marcar como comprovado o que só foi projetado.

- [ ] 8.1 Executar testes integrados com contas/armazenamentos distintos de dois turistas e dois prestadores: oferta → sessão → disputa por vaga → solicitação → confirmação/voucher → uso → realização → avaliação → missão; verificar estados e invariantes de AC03/AC05/AC09 e privacidade entre contas.
- [ ] 8.2 Ensaiar com API HTTP real e dois dispositivos/emuladores ou instâncias isoladas, contas de guia/barqueiro/cozinheira/artesã e turistas, cobrindo assentos/pessoas/porções e encontro educativo sem compra; verificar IDs de oferta, localidade/capa e fluxos autorizados, sem tratar mocks ou botões como funcionalidade concluída.
- [ ] 8.3 Interromper conexão antes do envio e após commit de solicitação/confirmação/consumo/conclusão/avaliação/atestado, encerrar/reabrir app e reenviar; verificar um recurso/efeito por operação, documento/progresso salvos offline, consumo offline bloqueado e pedido nunca confirmado prematuramente (ACOFF-1).
- [ ] 8.4 Ensaiar logout e troca de conta com requisição em andamento, fila antiga de catálogo/mídia e comandos novos pendentes; verificar resposta antiga descartada no contexto novo, retorno do dono com trabalho recuperável e consulta pública sem dados privados (ACOFF-2).
- [ ] 8.5 Ensaiar migração interrompida de banco/Hive populados e reversão operacional sem exclusão de tabelas/caixas, API antes do app e atendimento de reservas já confirmadas; verificar inventário inicial, IDs, bytes de imagens, localidades e payloads pendentes preservados, registrando limites do app antigo.
- [ ] 8.6 Executar os testes direcionados e os checks exigidos pelos arquivos alterados, incluindo análise Flutter e formatter PHP quando aplicável; verificar cobertura dos cenários das cinco specs e registrar comandos/resultados, banco/plataforma e lacunas observadas no relatório de implementação.
- [ ] 8.7 Realizar revisão visual/acessível dos novos fluxos em tela pequena, fonte ampliada e câmera indisponível, e sessão acompanhada com representantes comunitários para o vocabulário/provas das missões; verificar ações alcançáveis, compreensão de pendência versus confirmação e registrar feedback sem alegar validação de campo além do ensaio realizado.

## Workflow follow-up

- Após implementação e revisão, conciliar as garantias provisórias dos deltas de detalhe/perfil com esta evolução antes de sincronizar ou arquivar specs; não apagar os requisitos preservados de imagem, localidade, navegação e isolamento.
- Nenhum apply, deploy, migração de dados reais, sincronização de specs principais ou arquivamento faz parte desta etapa de proposta.
