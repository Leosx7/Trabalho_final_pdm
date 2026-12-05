# Etapa 3 — mapas sem backend próprio (em desenvolvimento)

Esta branch parte de etapa-2-treinos. Firebase Authentication e Firestore
continuam sendo usados diretamente pelo Flutter. Não são necessários Node.js,
npm ou Cloud Functions para o código da aplicação.

## Base (commit 1)

- Modelos, validações e contrato do serviço de mapas em Dart.
- Serviço simulado independente de rede e testes unitários.
- HTTP 1.6.0 como dependência direta, já presente no lockfile como transitiva.
- Configuração de chaves por plataforma, sem valores reais no repositório.
- Requisitos de SDK alinhados ao lockfile da etapa 2.

A tela de mapas continua como placeholder nesta etapa. As consultas reais,
renderização e configuração nativa serão integradas nos próximos commits.
Os arquivos de exemplo são preparação; ainda não habilitam APIs reais.

## Configuração prevista

Copie .env.example para .env apenas quando for testar os serviços mobile.
Use --dart-define-from-file=.env. O arquivo não deve ser versionado.
As chaves de renderização serão configuradas por plataforma:
android/local.properties, ios/Flutter/MapsKeys.xcconfig e web/maps_config.js.
Nunca inclua uma chave de servidor, conta de serviço ou credencial administrativa.
Chaves de cliente são extraíveis mesmo se não estiverem no Git. Restrinja APIs,
aplicações e cotas; revogue as chaves de teste após a avaliação.

## Verificação local

Na raiz, com Flutter >= 3.44.0 e Dart >= 3.13.0:

    flutter pub get --enforce-lockfile
    flutter analyze
    flutter test

O lockfile foi ajustado apenas para a classificação do HTTP já resolvido.
Não houve compilação nem execução de testes no ambiente de edição.
Não há deploy nem consultas externas no serviço simulado.
