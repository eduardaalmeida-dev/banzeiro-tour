# 🌿 Banzeiro Tour

<div align="center">

<img src="assets/logo-light.jpg" alt="Logo do Banzeiro Tour" width="220">

**Conectando visitantes, ecoturismo e serviços locais na Amazônia.**

![Status: em desenvolvimento](https://img.shields.io/badge/Status-Em_desenvolvimento-yellow)
![Projeto acadêmico](https://img.shields.io/badge/Projeto-Acad%C3%AAmico-0B7A43)
[![GitHub Stars](https://img.shields.io/github/stars/eduardaalmeida-dev/banzeiro-tour?style=social)](https://github.com/eduardaalmeida-dev/banzeiro-tour/stargazers)
[![GitHub Forks](https://img.shields.io/github/forks/eduardaalmeida-dev/banzeiro-tour?style=social)](https://github.com/eduardaalmeida-dev/banzeiro-tour/forks)

[Reportar Bug](https://github.com/eduardaalmeida-dev/banzeiro-tour/issues) · [Sugerir Melhoria](https://github.com/eduardaalmeida-dev/banzeiro-tour/issues)

**Primeira versão do README · Projeto em desenvolvimento**

</div>

---

## 📋 Sobre o Projeto

O **Banzeiro Tour** é um projeto acadêmico de aplicativo móvel voltado ao ecoturismo, ao turismo cultural e ao turismo de base comunitária na Amazônia. Sua proposta é aproximar visitantes de guias, barqueiros, artesãos, cozinheiros e pequenos empreendedores locais, ampliando a visibilidade dos serviços e valorizando o protagonismo das comunidades.

O projeto parte de dois desafios: a dificuldade de encontrar informações claras sobre os prestadores e a conectividade instável em rios, reservas e comunidades afastadas. A abordagem **offline-first** busca manter informações essenciais previamente sincronizadas no aparelho e permitir o envio posterior de determinadas operações quando houver conexão.

Desenvolvido no curso de **Análise e Desenvolvimento de Sistemas do CEUNI-FAMETRO**, o Banzeiro Tour se relaciona ao **ODS 8 — Trabalho Decente e Crescimento Econômico**, ao propor maior participação dos trabalhadores locais na atividade turística e na circulação de renda no território.

> 🚧 **Em desenvolvimento:** esta é a primeira versão da documentação. O aplicativo, seus requisitos e este README serão refinados gradualmente. Os recursos abaixo representam a direção do projeto e não indicam que todas as funcionalidades estejam concluídas ou validadas com usuários.

### ✨ Principais Funcionalidades

- 🧑‍🤝‍🧑 **Perfis de turistas e prestadores** — Acesso e interfaces específicas para turistas, barqueiros, guias, artesãs e cozinheiras, com uma base inicial de cadastro e autenticação.
- 🛶 **Vitrine de experiências e serviços locais** — Catálogos de passeios de barco, trilhas, artesanato e refeições, com telas de exploração e gerenciamento em desenvolvimento.
- 📶 **Dados locais e sincronização** — Base técnica com armazenamento no dispositivo e fila de operações para apoiar o uso em cenários de conexão limitada; o funcionamento offline completo ainda está em evolução.
- 🌱 **Passaporte Verde Comunitário** — Recurso planejado e representado no protótipo, com missões ligadas à história local, à preservação ambiental e ao consumo consciente.
- 🗺️ **Informações para trajetos e visitas** — Mapas e rotas acessíveis sem conexão contínua fazem parte da proposta e ainda dependem de implementação.
- 🎟️ **Reservas e interação com prestadores** — Agendamento, voucher digital, pagamentos e avaliações integram o planejamento e ainda não constituem um fluxo operacional completo.

---

## 🎬 Demonstração

### Screenshots

Prévia das telas atuais do aplicativo Flutter em formato de celular. Os perfis, nomes e catálogos mostrados utilizam **dados fictícios de demonstração**. As imagens acompanham o estado de desenvolvimento do projeto.

#### Acesso e cadastro

<table>
  <tr>
    <th>Login</th>
    <th>Cadastro de conta</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/login.png" alt="Tela de login do Banzeiro Tour com campos de e-mail e senha" width="260"></td>
    <td><img src="docs/screenshots/cadastro.png" alt="Tela de cadastro com seleção de perfil e formulário de dados pessoais" width="260"></td>
  </tr>
</table>

#### Tela inicial do turista

<p align="center">
  <img src="docs/screenshots/turista.png" alt="Tela inicial do turista com busca, categorias e catálogo de experiências" width="280">
</p>

#### Painéis dos prestadores

<table>
  <tr>
    <th>Barqueiro</th>
    <th>Guia</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/barqueiro.png" alt="Painel inicial do barqueiro com saídas de barco e indicadores de ocupação" width="260"></td>
    <td><img src="docs/screenshots/guia.png" alt="Painel inicial do guia com agenda e trilhas cadastradas" width="260"></td>
  </tr>
  <tr>
    <th>Artesã</th>
    <th>Cozinheira</th>
  </tr>
  <tr>
    <td><img src="docs/screenshots/artesa.png" alt="Painel inicial da artesã com estoque e vitrine de artesanato" width="260"></td>
    <td><img src="docs/screenshots/cozinheira.png" alt="Painel inicial da cozinheira com refeições e controle de porções" width="260"></td>
  </tr>
</table>

### GIF Demonstrativo

O GIF com os principais fluxos de uso ainda não foi disponibilizado. A demonstração será atualizada conforme o desenvolvimento avançar.

---

## 🛠️ Tecnologias Utilizadas

### Frontend móvel

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)

- **Flutter e Dart:** interfaces e fluxos do aplicativo móvel.
- **http:** comunicação com a API por HTTP/JSON e envio de mídia.
- **flutter_secure_storage:** armazenamento do token de autenticação.
- **image_picker:** seleção de imagens para o catálogo de artesanato.

### Backend

![PHP](https://img.shields.io/badge/PHP-777BB4?style=for-the-badge&logo=php&logoColor=white)
![Laravel](https://img.shields.io/badge/Laravel-FF2D20?style=for-the-badge&logo=laravel&logoColor=white)

- **PHP e Laravel:** API REST, validação, regras de acesso e persistência dos dados.
- **Laravel Sanctum:** autenticação por tokens nas rotas privadas.

### Armazenamento

| Tecnologia | Papel no projeto |
| --- | --- |
| Hive CE | Armazenamento local no aplicativo de catálogos, perfis, dados públicos e operações pendentes de sincronização. |
| SQLite | Banco padrão da configuração de desenvolvimento da API Laravel. |
| PostgreSQL | Banco central previsto no artigo; a API dispõe de conexão configurável para esse banco. |

O artigo considera SQLite e Hive para persistência móvel. Na base atual do aplicativo, o armazenamento local utiliza **Hive CE**; o SQLite citado na configuração atual está no backend. A escolha do banco da API depende das variáveis de ambiente.

### Ferramentas

![Git](https://img.shields.io/badge/Git-F05032?style=for-the-badge&logo=git&logoColor=white)

- **Flutter Test e PHPUnit:** testes do aplicativo e da API.
- **OpenSpec:** propostas, decisões e acompanhamento de mudanças.
- **Git e GitHub:** versionamento e colaboração.

A identidade visual está documentada em [docs/visual-identity.md](docs/visual-identity.md), com tokens em [app_visual_identity.dart](lib/core/theme/app_visual_identity.dart).

---

## 🚀 Começando

### 📦 Pré-requisitos

- **Git** para clonar o repositório.
- **Flutter SDK** com Dart compatível com `^3.13.5`, conforme [pubspec.yaml](pubspec.yaml).
- **PHP 8.3 ou superior, compatível com as dependências instaladas**, e **Composer**, conforme [api/composer.json](api/composer.json).
- **Extensões PHP exigidas pelo Composer**, incluindo suporte PDO ao banco escolhido; para o exemplo abaixo, SQLite.
- **Emulador Android ou dispositivo físico** configurado para executar o aplicativo.

### 💻 Instalação

Os exemplos abaixo usam **PowerShell** e uma instalação local nova. Se você já possui ambiente e dados configurados, preserve seu `.env` e seu banco; a preparação com seeder é destinada ao banco de desenvolvimento inicial.

**1. Clone o repositório e instale as dependências do aplicativo**

```powershell
git clone https://github.com/eduardaalmeida-dev/banzeiro-tour.git
cd banzeiro-tour
flutter pub get
```

**2. Instale as dependências da API e prepare o ambiente**

Na mesma janela, a partir da raiz do projeto:

```powershell
cd api
composer install
if (!(Test-Path .env)) { Copy-Item .env.example .env }
php artisan key:generate
```

O arquivo `.env` concentra a configuração local. Para seguir com o SQLite padrão, mantenha:

```dotenv
DB_CONNECTION=sqlite
```

O PostgreSQL previsto na arquitetura do artigo pode ser configurado pelas variáveis `DB_CONNECTION`, `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME` e `DB_PASSWORD`. O exemplo a seguir utiliza SQLite para acompanhar a configuração fornecida no repositório.

**3. Prepare o banco de desenvolvimento**

Ainda em `api/`, crie o arquivo SQLite somente se ele não existir e execute as migrações com o seeder inicial:

```powershell
if (!(Test-Path database/database.sqlite)) {
    New-Item -ItemType File -Path database/database.sqlite | Out-Null
}
php artisan migrate --seed
```

**4. Inicie a API**

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Mantenha esse terminal aberto. A API local atenderá em `http://127.0.0.1:8000/api`.

**5. Execute o aplicativo**

Em outro terminal, aberto na raiz `banzeiro-tour/`, com o emulador Android iniciado:

```powershell
flutter run
```

### 📱 Emulador Android e dispositivo físico

No emulador Android, o aplicativo usa por padrão `http://10.0.2.2:8000/api`. O endereço `10.0.2.2` permite acessar o `127.0.0.1` da máquina de desenvolvimento a partir do emulador.

Para testar em um dispositivo físico na mesma rede local, substitua o comando de inicialização da API por:

```powershell
# No terminal da API, dentro de api/
php artisan serve --host=0.0.0.0 --port=8000
```

No terminal do aplicativo, na raiz do projeto, informe um endereço que o dispositivo consiga alcançar:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:8000/api
```

Substitua `192.168.0.10` pelo IP local da máquina que executa a API. O uso de `0.0.0.0` aqui se destina ao teste na rede local. Para uma API publicada, configure `API_BASE_URL` com sua URL HTTPS.

### 🔑 Conta de desenvolvimento

Em um banco novo preparado com o seeder padrão, o login de teste é:

| Campo | Valor |
| --- | --- |
| E-mail | `test@example.com` |
| Senha | `password` |

Essa conta é exclusiva para desenvolvimento local. Você também pode criar uma conta pela tela de cadastro, com a API disponível.

---

## 📖 Como Usar

### Acesso e perfis

1. Inicie a API e execute o aplicativo conforme as instruções acima.
2. Faça login ou acesse o cadastro para escolher um perfil e preencher os dados solicitados.
3. Após a autenticação, explore a interface correspondente ao perfil cadastrado.

| Perfil | Interface e atividades em desenvolvimento |
| --- | --- |
| Turista | Exploração do catálogo público de experiências e serviços locais. |
| Barqueiro | Painel e cadastro de saídas de barco. |
| Guia | Painel e cadastro de trilhas. |
| Artesã | Painel e catálogo de artesanato, incluindo seleção de imagem. |
| Cozinheira | Painel e cadastro de refeições. |

### Dados locais e sincronização

Os catálogos utilizam armazenamento local e serviços de sincronização. Nos painéis acessíveis, os registros podem ser salvos no aparelho para envio posterior; salvar localmente não significa que o item já foi publicado ou recebido por outro usuário. Observe o estado de sincronização exibido na interface.

O schema local Hive 3 mantém as imagens privadas separadas do cache público,
preserva imagens de artesanato anteriores com autoria verificável e recupera
gravações interrompidas de dados, imagem e fila antes de continuar o uso. Registros
antigos sem dono permanecem separados e não são atribuídos à conta atual.
Os UUIDs privados de sincronização são mantidos; as ofertas recebem uma referência
pública própria na API. O cache antigo continua legível offline e é reconciliado
com essa referência quando a nova projeção é recebida. Voltar a um aplicativo
anterior pode exigir restauração de backup: não remova a base local sem preservar
as operações pendentes.

Os quatro cadastros permitem título público, descrição da própria oferta,
comunidade/localidade e preço com unidade de cobrança; trilhas também têm preço.
A capa é opcional, escolhida pela câmera ou galeria, com prévia e limite de
5 MiB em JPEG, PNG ou WebP. Os painéis permitem complementar e editar a mesma
oferta. Dados, imagem e fila são confirmados localmente antes do envio.

O turista toca no card para consultar o detalhe com os dados públicos reais do
prestador e os atributos de cada categoria. Voltar mantém busca, filtros,
páginas e posição da lista. Descrição, comunidade e preço de trilha antigos
desconhecidos aparecem como não informados.

Texto público e capas já sincronizados ficam disponíveis após reiniciar sem
internet. As imagens públicas têm orçamento separado de 50 MiB; downloads que
falham ou excedem o orçamento usam uma alternativa visual acessível e não
impedem a consulta do texto. A atualização da primeira página pode renovar os
dados salvos; a imagem é baixada em segundo plano. O detalhe mostra a data do
cache e avisa que capacidade, estoque e porções podem estar desatualizados.

O botão **“Agendar Experiência Direta”** apresenta somente **“Agendamento ainda
não disponível. Nenhuma reserva foi criada.”**. O handler está preparado para
a integração futura com RF03; esta etapa não cria reservas, vouchers,
pagamentos ou intenções persistidas.

O login e a criação de conta dependem de comunicação com a API. Na tela de
login, **“Consultar catálogo salvo”** abre somente as informações públicas
previamente sincronizadas, sem autenticar nem restaurar uma conta privada e sem
enviar sua fila. Sem cache, a tela informa que ainda não há catálogo salvo.
A autenticação offline de prestadores continua fora deste fluxo público.

### Limites desta etapa

A verificação dos prestadores é automática na base atual. O processo de verificação prévia das informações previsto no artigo ainda precisa evoluir; o cadastro atual não representa uma homologação administrativa concluída.

Mapas offline, Passaporte Verde, agendamento com confirmação, voucher, pagamentos e avaliações fazem parte da proposta acadêmica e da prototipação, mas ainda não estão disponíveis como um conjunto completo de funcionalidades operacionais. Algumas ações da interface exibem avisos de disponibilidade futura. A validação com usuários também seguirá nas próximas etapas do projeto.

---

## 🗂️ Estrutura de Pastas

```text
banzeiro-tour/
|-- lib/
|   |-- core/                 # Inicialização, serviços, sessão e tema
|   |-- domain/               # Modelos e regras de domínio
|   |-- data/                 # Persistência local e repositórios
|   |-- presentation/         # Telas, estado e componentes de interface
|   `-- main.dart             # Entrada do aplicativo Flutter
|-- api/
|   |-- app/                  # Controllers, modelos, validações e políticas
|   |-- config/               # Configuração da API
|   |-- database/             # Migrações, factories e seeders
|   |-- routes/               # Rotas HTTP
|   |-- tests/                # Testes da API
|   `-- .env.example          # Exemplo de configuração local
|-- assets/                   # Logos e recursos visuais
|-- docs/                     # Documentação de apoio
|   `-- screenshots/          # Capturas das telas para este README
|-- test/                     # Testes do aplicativo
|-- openspec/                 # Planejamento e acompanhamento de mudanças
|-- prototype/bolt-react/     # Protótipo React separado do aplicativo móvel
|-- android/                  # Projeto da plataforma Android
|-- ios/                      # Projeto da plataforma iOS
|-- pubspec.yaml              # Dependências e configuração Flutter
`-- README.md
```

A organização do Flutter separa apresentação, domínio, dados e serviços centrais. O protótipo em `prototype/bolt-react/` é um material separado; o caminho principal do aplicativo utiliza `lib/` e a API em `api/`.

---

## 🧪 Testes

Na raiz do projeto, execute a análise estática e os testes do aplicativo:

```powershell
flutter analyze
flutter test
```

Para os testes da API, a partir da raiz:

```powershell
cd api
php artisan test
```

O repositório contém testes de modelos, persistência, serviços de sincronização, autenticação, telas e API. Os comandos acima permitem verificar a base no seu ambiente; esta versão do README não apresenta métricas de cobertura ou certificação de conclusão dos recursos planejados.

---

## 🤝 Contribuindo

Sugestões, relatos de problemas e melhorias na documentação são bem-vindos. Como o projeto ainda está em desenvolvimento, descreva a proposta em uma [issue](https://github.com/eduardaalmeida-dev/banzeiro-tour/issues) para alinhar mudanças maiores.

1. Faça um fork do repositório.
2. Crie uma branch para a alteração: `git checkout -b feature/minha-melhoria`.
3. Implemente a mudança e execute as verificações pertinentes da seção de testes.
4. Registre suas alterações: `git commit -m "Descreve a melhoria"`.
5. Envie a branch ao seu fork: `git push origin feature/minha-melhoria`.
6. Abra um pull request explicando o que mudou e como foi verificado.

Ao contribuir com telas, consulte o [guia de identidade visual](docs/visual-identity.md). Ao atualizar a documentação, mantenha explícita a diferença entre recursos planejados e implementados.

---

## 📄 Licença

A licença própria do Banzeiro Tour ainda não foi definida em um arquivo na raiz do repositório. Esta seção será atualizada quando houver uma definição formal. As tecnologias e dependências utilizadas possuem suas respectivas licenças.

---

## 👩‍💻 Autores

Projeto desenvolvido por:

- **Leonardo Felipe Nascimento Pucu**
- **Maria Eduarda Almeida Costa** — GitHub: [@eduardaalmeida-dev](https://github.com/eduardaalmeida-dev)

Curso de **Análise e Desenvolvimento de Sistemas — CEUNI-FAMETRO**, Manaus, Amazonas.

---

## 🙏 Agradecimentos

- Ao **CEUNI-FAMETRO**, pelo contexto de formação acadêmica em que o projeto é desenvolvido.
- À professora **Luana Magalhães Leal**, pela orientação do trabalho.
- Às pessoas que participaram da pesquisa exploratória e contribuíram com percepções sobre a proposta.

---

<div align="center">

**⭐ Acompanhe a evolução do Banzeiro Tour e considere dar uma estrela!**

Feito com 💚 por Leonardo Felipe Nascimento Pucu e Maria Eduarda Almeida Costa.

**Tecnologia a serviço do turismo comunitário e da valorização da Amazônia.**

</div>
