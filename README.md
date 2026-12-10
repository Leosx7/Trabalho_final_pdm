# Treino em Dia

Aplicativo desenvolvido em Flutter para gerenciamento de treinos, acompanhamento da evolução física, registro de refeições e localização de academias.

Projeto acadêmico desenvolvido para a disciplina de Programação para Dispositivos Móveis do Instituto Federal do Piauí (IFPI).

## Funcionalidades

### Autenticação

- Cadastro de usuários.
- Login com e-mail e senha.
- Autenticação com conta Google.
- Recuperação de senha.
- Gerenciamento de sessão e logout.

### Treinos

- Criação, edição e exclusão de fichas de treino.
- Organização dos treinos por dia da semana.
- Gerenciamento de exercícios, séries, repetições e cargas.
- Temporizador de descanso entre séries.
- Registro da execução dos exercícios.
- Histórico de desempenho.
- Sugestões de progressão de carga mediante confirmação do usuário.

### Refeições

- Diário alimentar.
- Cadastro, edição e exclusão de refeições.
- Registro de alimentos, quantidades e consumo de água.
- Registro manual de calorias.
- Controle de refeições planejadas e consumidas.
- Resumo diário de consumo.

### Mapas

- Integração com Google Maps.
- Busca de academias e endereços.
- Obtenção da localização atual mediante permissão.
- Definição de origem e destino.
- Cálculo de rotas a pé e de carro.
- Exibição de distância e duração estimada.
- Modo demonstração com dados simulados.

## Tecnologias utilizadas

| Tecnologia              | Finalidade                                        |
| ----------------------- | ------------------------------------------------- |
| Flutter                 | Desenvolvimento da interface                      |
| Dart                    | Linguagem de programação                          |
| Firebase Authentication | Autenticação de usuários                          |
| Cloud Firestore         | Armazenamento de dados                            |
| Google Sign-In          | Autenticação com Google                           |
| Google Maps             | Renderização de mapas                             |
| Places API              | Busca de academias e endereços                    |
| Routes API              | Cálculo de rotas                                  |
| Geolocator              | Localização do dispositivo                        |
| Shared Preferences      | Armazenamento de preferências e contadores locais |
| Flutter Test            | Testes automatizados                              |

## Arquitetura

O projeto utiliza uma estrutura baseada no padrão MVC (Model-View-Controller), com separação entre interface, modelos de dados, controladores e serviços externos.

A integração com Firebase e os serviços de mapas é realizada diretamente pelo aplicativo, sem necessidade de um backend próprio em Node.js ou Cloud Functions.

## Estrutura do projeto

```text
Trabalho_final_pdm/
├── android/
├── ios/
├── web/
├── docs/
├── lib/
│   ├── config/
│   ├── controllers/
│   ├── models/
│   ├── services/
│   ├── utils/
│   ├── views/
│   │   ├── auth/
│   │   └── components/
│   ├── firebase_options.dart
│   └── main.dart
├── test/
├── .env.example
├── firebase.json
├── firestore.rules
├── pubspec.yaml
├── pubspec.lock
└── README.md
```

## Pré-requisitos

- Git.
- Flutter SDK 3.44.0 ou superior.
- Dart SDK 3.13.0 ou superior, inferior à versão 4.0.
- Android SDK e JDK 17 para execução no Android.
- Chrome para execução Web.
- macOS e Xcode para compilação no iOS.
- Projeto Firebase configurado.
- Chaves do Google Maps Platform para consultas reais.

## Instalação e execução

Clone o repositório:

```bash
git clone https://github.com/Leosx7/Trabalho_final_pdm.git
cd Trabalho_final_pdm
```

Instale as dependências:

```bash
flutter pub get
```

Verifique o ambiente:

```bash
flutter doctor
```

### Executar no navegador

```bash
flutter run -d chrome --web-port=9100
```

### Executar no Android

Liste os dispositivos disponíveis:

```bash
flutter devices
```

Execute o aplicativo:

```bash
flutter run -d ID_DO_DISPOSITIVO
```

## Configuração do Firebase

Para utilizar um projeto Firebase próprio, configure:

- Firebase Authentication.
- Provedores de autenticação por e-mail/senha e Google.
- Cloud Firestore.
- Aplicações correspondentes às plataformas utilizadas.
- Certificados SHA-1 e SHA-256 para autenticação Google no Android.
- Regras de segurança disponíveis em `firestore.rules`.

Utilize o FlutterFire CLI para gerar as configurações correspondentes ao seu projeto Firebase.

## Configuração do Google Maps

Habilite as APIs necessárias no Google Cloud Console:

- Maps SDK for Android.
- Maps SDK for iOS.
- Maps JavaScript API.
- Places API (New).
- Routes API.

Habilite somente os serviços necessários às plataformas utilizadas.

### Arquivos de configuração

| Arquivo                         | Finalidade                                                    |
| ------------------------------- | ------------------------------------------------------------- |
| `.env`                          | Chaves dos serviços de busca e rotas para dispositivos móveis |
| `android/local.properties`      | Chave de renderização Android                                 |
| `ios/Flutter/MapsKeys.xcconfig` | Chave de renderização iOS                                     |
| `web/maps_config.js`            | Chave da integração Web                                       |

Utilize os arquivos de exemplo disponíveis no repositório como referência.

### Parâmetros de execução do Google Maps

| Parâmetro | Finalidade |
| --- | --- |
| `MAPS_CONFIGURED=true` | Habilita a utilização dos serviços reais de mapas |
| `MAPS_CONFIGURED=false` | Desabilita as consultas reais |
| `MAPS_DEMO=true` | Ativa o modo demonstração com dados fictícios |
| `MAPS_DEMO=false` | Desativa o modo demonstração |

Para utilizar os serviços reais do Google Maps, configure explicitamente `MAPS_CONFIGURED=true` e `MAPS_DEMO=false`.

O modo demonstração tem prioridade sobre a configuração de consultas reais. Portanto, `MAPS_DEMO=true` impede consultas reais mesmo quando `MAPS_CONFIGURED=true`.

### Execução com mapas reais no Android

```bash
flutter run -d ID_DO_DISPOSITIVO --dart-define=MAPS_CONFIGURED=true --dart-define=MAPS_DEMO=false --dart-define-from-file=.env
```

### Execução com mapas reais na Web

```bash
flutter run -d chrome --web-port=9100 --dart-define=MAPS_CONFIGURED=true --dart-define=MAPS_DEMO=false
```

### Modo demonstração (opcional)

O módulo de mapas pode ser utilizado com locais e rotas fictícios, sem realizar consultas às APIs do Google Maps.

```bash
flutter run -d chrome --web-port=9100 --dart-define=MAPS_CONFIGURED=false --dart-define=MAPS_DEMO=true
```

O modo demonstração dos mapas não desativa a autenticação Firebase.

## Segurança

- Separação dos registros de cada usuário pelo UID de autenticação.
- Regras de acesso ao Cloud Firestore.
- Validação de dados e formulários.
- Solicitação de permissão para acesso à localização.
- Limites locais de consultas ao módulo de mapas.
- Configuração de chaves por plataforma.

As chaves de APIs utilizadas pelo cliente são extraíveis. Devem possuir restrições de aplicação, serviços autorizados e cotas configuradas no Google Cloud.

Os limites locais de consultas não substituem os controles de segurança e cotas do provedor.

Não versione senhas, credenciais administrativas ou arquivos locais contendo chaves.

## Testes

Execute a análise estática do código:

```bash
flutter analyze
```

Execute os testes automatizados:

```bash
flutter test
```

O projeto possui testes relacionados a:

- Validação de formulários.
- Treinos e refeições.
- Serviços de localização.
- Busca de locais e cálculo de rotas.
- Controladores e componentes de interface.
- Limites locais de consultas de mapas.

## Documentação

A documentação complementar está disponível no diretório `docs/`:

- [Etapa 2 — Firebase e gerenciamento de dados](docs/ETAPA_2.md)
- [Melhorias de treinos e refeições](docs/MELHORIAS_ETAPA_2.md)
- [Etapa 3 — Integração com mapas](docs/ETAPA_3_DART.md)

## Equipe

- Paulo Gabriel
- Isaac Borges
- Leonardo José

**Instituição:** Instituto Federal do Piauí (IFPI).

**Disciplina:** Programação para Dispositivos Móveis.
