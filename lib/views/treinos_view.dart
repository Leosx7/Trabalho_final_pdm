import 'package:flutter/material.dart';
import '../controllers/rotina_controller.dart';
import '../models/ficha.dart';
import '../controllers/detalhes_rotina_controller.dart';
import '../services/rotina_service.dart';
import 'components/componentes.dart';
import 'components/estado_dados.dart';
import 'components/formularios_rotina.dart';
import 'ficha_view.dart';

class TreinosView extends StatefulWidget {
  final String uid;
  const TreinosView({super.key, required this.uid});
  @override
  State<TreinosView> createState() => _TreinosViewState();
}
class _TreinosViewState extends State<TreinosView> {
  late final service = RotinaService(widget.uid);
  late final fichas = service.observarFichas();

  Future<void> formulario([Ficha? ficha]) async {
    final titulo = TextEditingController(text: ficha?.titulo ?? '');
    final grupo = TextEditingController(text: ficha?.grupo ?? '');
    final objetivo = TextEditingController(text: ficha?.objetivo ?? '');
    final minutos = TextEditingController(text: (ficha?.minutos ?? 0) == 0 ? '' : ficha!.minutos.toString());
    var dia = ficha?.diaSemana ?? DateTime.now().weekday;
    try {
      await abrirFormulario(context, titulo: ficha == null ? 'Nova ficha' : 'Editar ficha',
        campos: (atualizar) => Column(mainAxisSize: MainAxisSize.min, children: [
          CampoRotina(controller: titulo, rotulo: 'Título (ex.: Treino A)', validar: RotinaController.texto),
          CampoRotina(controller: grupo, rotulo: 'Grupo muscular', validar: RotinaController.texto),
          CampoRotina(controller: objetivo, rotulo: 'Objetivo (opcional)', validar: (v) => DetalhesRotinaController.textoOpcional(v, max: 80)),
          CampoRotina(controller: minutos, rotulo: 'Duração estimada (min)', teclado: TextInputType.number,
            validar: (v) => DetalhesRotinaController.inteiro(v, min: 1, max: 600, opcional: true)),
          DropdownButtonFormField<int>(initialValue: dia, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Dia da semana'),
            items: List.generate(7, (i) => DropdownMenuItem(value: i + 1, child: Text(RotinaController.dias[i]))),
            onChanged: (v) { if (v != null) atualizar(() => dia = v); }),
        ]), salvar: () async {
          if (ficha == null) {
            await service.criarFicha(titulo.text.trim(), grupo.text.trim(), dia, objetivo: objetivo.text.trim(), minutos: int.tryParse(minutos.text.trim()) ?? 0);
          } else {
            await service.editarFicha(ficha.id, titulo.text.trim(), grupo.text.trim(), dia, objetivo: objetivo.text.trim(), minutos: int.tryParse(minutos.text.trim()) ?? 0);
          }
        });
    } finally { titulo.dispose(); grupo.dispose(); objetivo.dispose(); minutos.dispose(); }
  }

  @override
  Widget build(BuildContext context) => ConteudoPagina(child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Meus treinos', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const Text('Suas fichas da semana'), const SizedBox(height: 20),
      StreamBuilder<List<Ficha>>(stream: fichas, builder: (context, snap) => estadoDados(snap, (lista) =>
        Column(children: [
          if (lista.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Nenhuma ficha cadastrada. Crie a primeira!')),
          for (final ficha in lista) Card(child: ListTile(
            leading: const Icon(Icons.fitness_center),
            title: Text(ficha.titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${ficha.grupo}\n${RotinaController.dias[ficha.diaSemana - 1]} • ${ficha.exercicios.length} exercícios${ficha.objetivo.isEmpty ? '' : '\nObjetivo: ${ficha.objetivo}'}'),
            isThreeLine: true,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FichaView(uid: widget.uid, fichaId: ficha.id))),
            trailing: PopupMenuButton<String>(tooltip: 'Opções da ficha',
              onSelected: (v) {
                if (v == 'editar') { formulario(ficha); }
                else { executarExclusao(context, ficha.titulo, () => service.excluirFicha(ficha.id)); }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(value: 'excluir', child: Text('Excluir'))]),
          )),
        ]))),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: formulario, icon: const Icon(Icons.add), label: const Text('Nova ficha')),
    ],
  ));
}
