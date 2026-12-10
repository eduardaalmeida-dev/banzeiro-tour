<p align="center"><a href="https://laravel.com" target="_blank"><img src="https://raw.githubusercontent.com/laravel/art/master/logo-lockup/5%20SVG/2%20CMYK/1%20Full%20Color/laravel-logolockup-cmyk-red.svg" width="400" alt="Laravel Logo"></a></p>

<p align="center">
<a href="https://github.com/laravel/framework/actions"><img src="https://github.com/laravel/framework/workflows/tests/badge.svg" alt="Build Status"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/dt/laravel/framework" alt="Total Downloads"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/v/laravel/framework" alt="Latest Stable Version"></a>
<a href="https://packagist.org/packages/laravel/framework"><img src="https://img.shields.io/packagist/l/laravel/framework" alt="License"></a>
</p>

## About Laravel

Laravel is a web application framework with expressive, elegant syntax. We believe development must be an enjoyable and creative experience to be truly fulfilling. Laravel takes the pain out of development by easing common tasks used in many web projects, such as:

- [Simple, fast routing engine](https://laravel.com/docs/routing).
- [Powerful dependency injection container](https://laravel.com/docs/container).
- Multiple back-ends for [session](https://laravel.com/docs/session) and [cache](https://laravel.com/docs/cache) storage.
- Expressive, intuitive [database ORM](https://laravel.com/docs/eloquent).
- Database agnostic [schema migrations](https://laravel.com/docs/migrations).
- [Robust background job processing](https://laravel.com/docs/queues).
- [Real-time event broadcasting](https://laravel.com/docs/broadcasting).

Laravel is accessible, powerful, and provides tools required for large, robust applications.

## API de cadastro

`POST /api/register` cria uma conta e retorna um token Sanctum. Informe um dos
perfis `turista`, `barqueiro`, `guia`, `artesa` ou `cozinheira` em
`profile_type`.

Todos os perfis enviam `name`, `email` e `password`. Turistas também enviam um
objeto não vazio em `travel_preferences`. Prestadores enviam `phone`,
`service_description` e um objeto não vazio em `professional_metadata`:

```json
{
  "name": "Maria das Águas",
  "email": "maria@example.com",
  "password": "uma-senha-segura",
  "profile_type": "guia",
  "phone": "+5592999999999",
  "service_description": "Guias de trilhas comunitárias.",
  "professional_metadata": {
    "experience_years": 5
  }
}
```

Uma criação bem-sucedida responde com `201` e não inclui a senha. Prestadores
recebem `verified: false` até a homologação administrativa:

```json
{
  "user": {
    "id": 1,
    "name": "Maria das Águas",
    "email": "maria@example.com",
    "profile_type": "guia",
    "verified": false
  },
  "token": "token-sanctum"
}
```

Para executar a API com PostgreSQL, configure o ambiente sem versionar
credenciais reais:

```dotenv
DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=banzeiro_tour
DB_USERNAME=postgres
DB_PASSWORD=
```

## API de ofertas dos prestadores

As rotas `/api/me/catalog/{type}` exigem token Sanctum. Os tipos são
`boat-trips` (barqueiro), `trails` (guia), `crafts` (artesã) e `meals`
(cozinheira); cada conta consulta e altera somente suas ofertas.

`POST` recebe `client_uuid` UUID e os campos operacionais da categoria.
Uma criação retorna 201; repetir o UUID na mesma conta retorna 200 com o
registro existente. `PATCH /api/me/catalog/{type}/{clientUuid}` recebe os
mesmos campos e a `version` conhecida. Versão divergente retorna 409 com
`current`; dados inválidos retornam 422 com `errors` por campo.

O contrato enriquecido acrescenta `presentation_version: 1` e exige:

| Campo | Regra |
| --- | --- |
| `public_title` | Texto próprio da oferta, obrigatório, até 255 caracteres |
| `offer_description` | Descrição da oferta, obrigatória, até 10000 caracteres; independente de `service_description` |
| `community` | Comunidade/localidade, obrigatória, até 255 caracteres |
| `price_unit` | `seat`, `person`, `piece` ou `portion`, conforme a categoria |
| Preço | BRL, maior que zero, até 99999999,99 e duas casas decimais; vírgula ou ponto aceitos |

Barcos conservam `price_per_seat`; trilhas passam a receber `price` por
pessoa; artesanato e refeições conservam `price`, por peça e por porção.
Os campos operacionais continuam obrigatórios. Exemplo de trilha:

```json
{
  "client_uuid": "0808f361-ecbb-4e40-a010-5cfc0d03234d",
  "presentation_version": 1,
  "name": "Trilha da Samaúma",
  "public_title": "Caminhada guiada na floresta",
  "offer_description": "Percurso acompanhado pelo guia da comunidade.",
  "community": "Tumbira",
  "price": "87.50",
  "price_unit": "person",
  "level": "Leve",
  "duration": "2h",
  "gps_coordinates": "Não capturado",
  "max_people": 8
}
```

O recurso próprio mantém o envelope `id`, `client_uuid`, `type`, `data`,
`publication_state`, `published_at`, `version` e `updated_at`. Os campos de
apresentação e operacionais ficam em `data`. A listagem retorna
`{"data": [...], "next_cursor": null}` e aceita `cursor`/`per_page`.

Clientes e filas anteriores sem `presentation_version` continuam aceitos.
Campos novos omitidos não apagam dados enriquecidos. Campos novos enviados
vazios, nulos ou com discriminador inválido são rejeitados. Não se presume
preço zero, descrição do prestador ou comunidade para registros antigos.
Novas colunas são anuláveis para preservar esses registros. A migração
aditiva não deve ser revertida por remoção de colunas após receber dados
reais; prefira correção posterior e backup antes da atualização.

## Identidade pública das ofertas

O catálogo público usa `id` no formato `tipo:public_uuid` e
`identity_version: 2`. Esse UUID é gerado pelo servidor e permanece imutável.
O UUID privado `client_uuid` continua associado à conta nas rotas de escrita
e na fila offline. Duas contas podem usar o mesmo `client_uuid` sem compartilhar
a identidade pública nem a capa. Enviar `public_uuid` no cadastro não permite
escolher ou alterar essa identidade.

A migração atribui UUIDs públicos aos registros anteriores, preservando seus
UUIDs privados e versões. `legacy_id` no feed permite ao aplicativo reconciliar
o cache antigo após a conexão retornar; não é um identificador aceito para
acesso remoto à capa. O conteúdo salvo continua consultável antes da atualização.
Conhecer um UUID público não concede permissão para alterar a oferta ou ler
dados privados.

## Capas e projeção pública

`POST /api/me/catalog/{type}/{clientUuid}/media` recebe multipart com
`client_uuid` da mídia, `file`, `role=cover` e `item_version` da oferta.
Aceita JPEG, PNG ou WebP até 5120 KiB. O arquivo fica em disco privado.
Uma nova capa retorna 201 e incrementa a versão da oferta; repetir a mesma
mídia retorna 200 sem reativar uma capa superada. A resposta preserva os
campos de mídia e acrescenta `item` com a oferta canônica. Versão
desatualizada ou UUID de mídia vinculado a outra oferta retorna 409;
arquivo inválido retorna 422. Uploads antigos sem `role` continuam aceitos
e não substituem uma capa já confirmada pelo contrato novo.

A associação é transacional e serializa uploads da mesma conta antes de
gravar o arquivo. No SQLite, uma escrita sem alteração da chave do usuário
reserva o escritor antes das leituras da transação, pois `FOR UPDATE` não
oferece esse bloqueio. O teste `CatalogConcurrentCoverTest` usa dois processos
e comprova respostas 201/200, uma única mídia e um único incremento de versão.

`GET /api/experiences/{publicId}/cover/{mediaUuid}` serve somente a capa
atual. Sem token, exige oferta publicada de prestador verificado; o dono
autenticado pode consultar sua própria capa sem publicação. As demais
combinações retornam 404. O caminho de armazenamento não é público.

`GET /api/experiences` mantém filtros `category`, `query`, `cursor` e
`per_page`, com envelope `data`/`next_cursor`. Cada item inclui título,
descrição própria, `community`, preço/unidade, nome/função/verificação do
prestador, `image_url`, `image_revision`, `updated_at` e `details` da categoria.
`projection_schema_version: 1` identifica o conteúdo enriquecido. Campos
desconhecidos de ofertas antigas ficam nulos; não se copia descrição de perfil
para a descrição da oferta. Telefone, e-mail, coordenadas precisas, caminhos
locais e metadados privados não entram na projeção.

Para migrar mídia antiga gerenciada, após backup e publicação da API, execute
`php artisan app:backfill-catalog-covers`. O comando é retomável: confirma a
cópia privada e o vínculo antes de retirar o original público. Referências
externas, arquivos ausentes e associações ambíguas produzem pendências e
saída diferente de zero. Corrija os casos apontados e repita; não é necessário
recadastrar a oferta. A reversão operacional mantém arquivos, colunas e API
compatível; não apague capas ou colunas novas após receber dados reais.

## Learning Laravel

Laravel has the most extensive and thorough [documentation](https://laravel.com/docs) and video tutorial library of all modern web application frameworks, making it a breeze to get started with the framework.

In addition, [Laracasts](https://laracasts.com) contains thousands of video tutorials on a range of topics including Laravel, modern PHP, unit testing, and JavaScript. Boost your skills by digging into our comprehensive video library.

You can also watch bite-sized lessons with real-world projects on [Laravel Learn](https://laravel.com/learn), where you will be guided through building a Laravel application from scratch while learning PHP fundamentals.

## Agentic Development

Laravel's predictable structure and conventions make it ideal for AI coding agents like Claude Code, Cursor, and GitHub Copilot. Install [Laravel Boost](https://laravel.com/docs/ai) to supercharge your AI workflow:

```bash
composer require laravel/boost --dev

php artisan boost:install
```

Boost provides your agent 15+ tools and skills that help agents build Laravel applications while following best practices.

## Contributing

Thank you for considering contributing to the Laravel framework! The contribution guide can be found in the [Laravel documentation](https://laravel.com/docs/contributions).

## Code of Conduct

In order to ensure that the Laravel community is welcoming to all, please review and abide by the [Code of Conduct](https://laravel.com/docs/contributions#code-of-conduct).

## Security Vulnerabilities

If you discover a security vulnerability within Laravel, please send an e-mail to Taylor Otwell via [taylor@laravel.com](mailto:taylor@laravel.com). All security vulnerabilities will be promptly addressed.

## License

The Laravel framework is open-sourced software licensed under the [MIT license](https://opensource.org/licenses/MIT).
