# Tasks

## 1. Homologação automática e dados existentes

- [x] 1.1 Criar uma migração que defina `provider_profiles.verified` como verdadeiro por padrão e homologue todos os perfis de prestador existentes, preservando os demais campos; verificar a migração em um banco com perfil pendente.
- [x] 1.2 Atualizar o modelo e a factory de perfil de prestador para refletir o novo padrão e ajustar o teste de relacionamento de perfis; verificar com o teste de feature correspondente.

## 2. Cadastro e catálogo público

- [x] 2.1 Fazer o controlador de cadastro persistir explicitamente novos prestadores como homologados e retornar `verified: true`; atualizar os testes de registro e verificar com `php artisan test --filter=RegistrationTest`.
- [x] 2.2 Atualizar a cobertura da vitrine pública para demonstrar que um item publicado por prestador homologado automaticamente é retornado e que item em rascunho continua oculto; verificar com `php artisan test --filter=PublicExperienceTest`.

## 3. Sincronização por perfil

- [x] 3.1 Restringir a consulta de catálogo próprio ao tipo de perfil autenticado e ignorá-la para turistas, mantendo a atualização da vitrine pública; verificar com testes do coordenador de sincronização.

## 4. Validação integrada

- [ ] 4.1 Executar as migrações no banco local e validar que o perfil `guia@gmail.com` fica homologado; sincronizar e atualizar a vitrine turística para confirmar a chegada da trilha publicada.
- [ ] 4.2 Executar a suíte Laravel relevante e as verificações de estilo configuradas pelo projeto, registrando resultados sem regressões.

## Workflow follow-up

- Arquivar a mudança após a revisão e confirmação do fluxo no emulador.
