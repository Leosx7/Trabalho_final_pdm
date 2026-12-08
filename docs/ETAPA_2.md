# Etapa 2 — configuração e validação

Implementação adaptada do pacote da equipe. Preserva a configuração Firebase já registrada e o módulo de mapas da etapa 3. As fichas, exercícios e refeições ficam em coleções por UID; fichas da prévia em memória não são migradas.

1. No Firebase Console do projeto da equipe, habilite Email/senha e Google em Authentication. Para Web, autorize localhost em Settings > Authorized domains. Use porta estável.
2. Para Google nativo, configure SHA-1/SHA-256 no Android e atualize google-services.json; para iOS, confira configuração OAuth, URL schemes e requisitos de SDK em macOS. A implementação usa GoogleAuthProvider via signInWithPopup na Web e signInWithProvider no nativo, sem dependência adicional google_sign_in. Consulte https://firebase.google.com/docs/auth/flutter/federated-auth.
3. Revise as regras e publique: firebase deploy --only firestore:rules --project treino-em-dia-cf8e0. Não use regras abertas. O esquema valida os campos principais e tamanho da lista de exercícios, mas não valida individualmente cada item no servidor.
4. Execute flutter pub get, flutter analyze, flutter test e flutter run -d chrome --web-port=9100. Valide cadastro, login, logout, recuperação, Google, CRUD de fichas/exercícios/refeições, Home e persistência após reabrir. Use contas de teste.
5. Para testar isolamento sem produção, execute firebase emulators:start --only auth,firestore --project treino-em-dia-cf8e0 e inicie o app com --dart-define=USE_FIREBASE_EMULATORS=true. Em Android emulador use também --dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2. Teste acesso cruzado entre dois UIDs com o emulador e regras.
6. Não publique credenciais administrativas, senhas ou chaves privadas. O mapa continua reservado ao Isaac.

Estado: implementação inicial revisada por leitura, sem execução do SDK Flutter ou testes externos neste ambiente. A equipe deve verificar os fluxos e regras antes de considerar a entrega finalizada.
