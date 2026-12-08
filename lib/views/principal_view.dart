import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../utils/mensagens.dart';
import 'inicio_view.dart';
import 'treinos_view.dart';
import 'refeicoes_view.dart';
import 'mapa_view.dart';

class PrincipalView extends StatefulWidget {
  final String uid, nome;
  const PrincipalView({super.key, required this.uid, required this.nome});
  @override
  State<PrincipalView> createState() => _PrincipalViewState();
}
class _PrincipalViewState extends State<PrincipalView> {
  int abaAtual = 0;
  bool saindo = false;
  void abrirAba(int indice) => setState(() => abaAtual = indice);

  Future<void> sair() async {
    setState(() => saindo = true);
    try { await AuthService().sair(); }
    catch (e) { if (mounted) mostrarMensagem(context, mensagemErro(e)); }
    finally { if (mounted) setState(() => saindo = false); }
  }

  @override
  Widget build(BuildContext context) {
    final paginas = [
      InicioView(uid: widget.uid, nome: widget.nome, abrirAba: abrirAba),
      TreinosView(uid: widget.uid), RefeicoesView(uid: widget.uid), MapaView(uid: widget.uid, key: ValueKey(widget.uid)),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('treino em dia', style: TextStyle(fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        actions: [IconButton(tooltip: 'Sair da conta', onPressed: saindo ? null : sair,
          icon: const Icon(Icons.logout))]),
      body: paginas[abaAtual],
      bottomNavigationBar: NavigationBar(selectedIndex: abaAtual, onDestinationSelected: abrirAba,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Início'),
          NavigationDestination(icon: Icon(Icons.fitness_center), label: 'Treinos'),
          NavigationDestination(icon: Icon(Icons.restaurant), label: 'Refeições'),
          NavigationDestination(icon: Icon(Icons.place_outlined), label: 'Mapa'),
        ]),
    );
  }
}
