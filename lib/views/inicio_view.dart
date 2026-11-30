import 'package:flutter/material.dart';
import '../models/ficha.dart';
import '../services/rotina_service.dart';
import '../utils/formatadores.dart';
import '../utils/tema.dart';
import 'components/componentes.dart';
import 'components/estado_dados.dart';
import 'ficha_view.dart';

class InicioView extends StatefulWidget {
  final String uid, nome;
  final ValueChanged<int> abrirAba;
  const InicioView({super.key, required this.uid, required this.nome, required this.abrirAba});
  @override
  State<InicioView> createState() => _InicioViewState();
}
class _InicioViewState extends State<InicioView> {
  late final fichas = RotinaService(widget.uid).observarFichas();
  @override
  Widget build(BuildContext context) => ConteudoPagina(child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Olá, ${widget.nome}!', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const SizedBox(height: 5),
      Text(dataPorExtenso(DateTime.now()), style: const TextStyle(color: textoSecundario)),
      const SizedBox(height: 24),
      StreamBuilder<List<Ficha>>(stream: fichas, builder: (context, snap) => estadoDados(snap, (lista) {
        final hoje = lista.where((f) => f.diaSemana == DateTime.now().weekday).toList();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (hoje.isEmpty) _treino(null) else for (final ficha in hoje) _treino(ficha),
        ]);
      })),
      const SizedBox(height: 24),
      const Text('Sua rotina', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _rotina('Meus treinos', 'Organize suas fichas', Icons.fitness_center, 1),
      const SizedBox(height: 12),
      _rotina('Diário alimentar', 'Registre suas refeições', Icons.restaurant, 2),
    ],
  ));
  Widget _treino(Ficha? ficha) => Card(color: verdeEscuro, child: InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: ficha == null ? () => widget.abrirAba(1) : () => Navigator.push(context,
      MaterialPageRoute(builder: (_) => FichaView(uid: widget.uid, fichaId: ficha.id))),
    child: Padding(padding: const EdgeInsets.all(22), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('SEU TREINO DE HOJE', style: TextStyle(color: verdeClaro, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        Text(ficha?.grupo ?? 'Nenhuma ficha para hoje', style: const TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(ficha == null ? 'Organizar meus treinos' : '${ficha.exercicios.length} exercícios • Ver ficha',
          style: const TextStyle(color: Colors.white)),
      ],
    )),
  ));
  Widget _rotina(String titulo, String subtitulo, IconData icone, int aba) => Card(color: fundoCard,
    child: ListTile(leading: Icon(icone, color: verdePrincipal), title: Text(titulo),
      subtitle: Text(subtitulo), trailing: const Icon(Icons.chevron_right), onTap: () => widget.abrirAba(aba)));
}
