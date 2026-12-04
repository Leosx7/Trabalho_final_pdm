import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/mapa_service.dart';
import 'utils/tema.dart';
import 'views/auth/acesso_view.dart';
import 'views/principal_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    if (const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
      const host = String.fromEnvironment('FIREBASE_EMULATOR_HOST', defaultValue: '127.0.0.1');
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      FirebaseFunctions.instanceFor(region: MapaService.regiao)
          .useFunctionsEmulator(host, 5001);
    }
    runApp(const TreinoEmDiaApp());
  } catch (_) {
    runApp(const TreinoEmDiaApp(erroInicial: true));
  }
}
class TreinoEmDiaApp extends StatelessWidget {
  final bool erroInicial;
  const TreinoEmDiaApp({super.key, this.erroInicial = false});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Treino em Dia', debugShowCheckedModeBanner: false, theme: criarTema(),
    locale: const Locale('pt', 'BR'), supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: erroInicial
      ? const Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24),
          child: Text('Não foi possível iniciar o Firebase. Confira a configuração e reinicie.'))))
      : const SessaoView(),
  );
}
class SessaoView extends StatefulWidget {
  const SessaoView({super.key});
  @override
  State<SessaoView> createState() => _SessaoViewState();
}
class _SessaoViewState extends State<SessaoView> {
  late final Stream<User?> sessao = AuthService().usuarios;
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: sessao,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Scaffold(body: Center(child: Text('Falha ao consultar sessão.')));
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      final user = snapshot.data;
      if (user == null) return const AcessoView();
      return PrincipalView(key: ValueKey(user.uid), uid: user.uid,
        nome: user.displayName ?? user.email ?? 'Atleta');
    },
  );
}
