# Proposal

## Why

O catálogo já permite conhecer ofertas reais e consultá-las offline, mas o turista ainda não consegue reservar, receber voucher, comprovar a realização e avaliar a experiência. Esta mudança completa RF03 e RF05 e transforma a proposta cultural de RF09 em um primeiro Passaporte Verde operacional, respeitando os limites documentados no artigo e a conectividade das comunidades.

## What Changes

- Integrar “Agendar Experiência Direta” a solicitações de reserva para passeios de barco, trilhas/vivências guiadas e refeições com sessões explicitamente cadastradas. Datas, horários e limites pertencem às sessões: assentos, pessoas e porções mantêm semânticas distintas. Artesanato continua como produto de catálogo, sem converter estoque em vagas nem criar pedidos de compra nesta entrega.
- Consultar disponibilidade no servidor, reter capacidade durante a solicitação por prazo limitado e permitir confirmação, recusa, expiração e cancelamento com transições e devolução de capacidade verificáveis. A confirmação depende do prestador responsável e da disponibilidade autoritativa, sem pagamento integrado.
- Emitir um voucher único por reserva confirmada, com código e QR Code, consulta privada pelo turista, consumo único pelo responsável e registro separado de realização. Consulta offline é permitida; validação e consumo exigem resposta do servidor.
- Permitir nota e comentário de uma participação realizada por conta turista, com unicidade, edição/exclusão pelo autor, agregados reais por oferta/prestador e identificação pública mínima. Ausência de avaliações não recebe nota demonstrativa.
- Criar catálogo inicial proposto de quatro missões de história, conhecimentos comunitários, cuidado ambiental e valorização dos serviços locais, com critérios e comprovação explícitos. Eventos confiáveis permitem concessão automática; outras atividades exigem atestado do prestador vinculado. Selos únicos e progressão ficam persistidos por turista, sem exigir compra ou utilizar GPS simulado como evidência.
- Ativar a página Passaporte, Meus Vouchers, indicadores reais no perfil e “Liberar Selo no Passaporte Verde” no painel do guia. Preservar o contador atual de experiências disponíveis e o contexto do catálogo.
- Acrescentar armazenamento Hive e operações tipadas à sincronização existente, com estados locais de pendência separados dos estados de negócio, idempotência no servidor, recuperação após reinício e isolamento por conta.
- Entregar somente planejamento nesta etapa. Não incluir RF04, gateways, Pix, cartão, carteira digital, chat, mapas/GPS reais, ranking, recompensas financeiras ou refatorações gerais.

## Capabilities

### New Capabilities

- `tourism/experience-booking`: sessões por categoria, disponibilidade, solicitação e ciclo de vida de reservas, incluindo integração com o detalhe existente.
- `tourism/experience-vouchers`: emissão, consulta privada, consumo único e comprovação da realização.
- `tourism/experience-reviews`: elegibilidade, autoria, unicidade e apresentação de avaliações reais de ofertas e prestadores.
- `tourism/community-green-passport`: missões culturais/ambientais, comprovação, autorização, selos, progressão e integração com perfil/painéis.
- `sync/tourism-operations`: persistência e reconciliação dos novos domínios, preservando a fila de catálogo e mídia.

### Modified Capabilities

Nenhuma spec principal existe (`openspec list --specs`). As capacidades novas complementam os deltas não arquivados; não se declara alteração de uma spec principal inexistente. Esta entrega sucede expressamente a ação provisória de `tourism/experience-details` e os atalhos/indicadores “Em breve” de `tourism/tourist-profile`, mantendo suas demais garantias. Antes de consolidar/arquivar, conciliar esses pontos com as mudanças `enriquecer-ofertas-e-detalhamento-turista` e `adicionar-perfil-turista-e-localidades-turisticas`, sem editar seus artefatos nesta proposta.

## Impact

API Laravel: tabelas e migrações aditivas, relações com usuários/ofertas, políticas por proprietário, contratos REST privados, leitura pública de avaliações, transações de capacidade e comandos idempotentes. Flutter/Hive CE: novos modelos/repositórios, migração a partir do schema 4, fila tipada e recuperação, cliente HTTP e extensões de `SyncCoordinator`, navegação turística, detalhes e painéis existentes. Reaproveitar identidades públicas `tipo:public_uuid`, perfis Sanctum, capas, localidades e caches; não derivar reservas dos contadores manuais existentes.

Geração/leitura de QR demanda avaliar dependências na implementação, com entrada manual de código como alternativa acessível e compatibilidade web/mobile. Nenhuma dependência é adicionada nesta proposta. A verificação futura inclui autorização, concorrência real, idempotência, realização, avaliações, missões e ensaio entre contas distintas com API real e perda de conexão. As decisões propostas, divergências do artigo e pendências de validação comunitária constam em `design.md`.
