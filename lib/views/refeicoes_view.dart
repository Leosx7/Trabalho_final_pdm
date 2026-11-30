import 'package:flutter/material.dart';
import '../controllers/rotina_controller.dart';
import '../models/refeicao.dart';
import '../services/rotina_service.dart';
import '../utils/formatadores.dart';
import 'components/componentes.dart';
import 'components/estado_dados.dart';
import 'components/formularios_rotina.dart';

class RefeicoesView extends StatefulWidget {
  final String uid;
  const RefeicoesView({super.key, required this.uid});
  @override
  State<RefeicoesView> createState() => _RefeicoesViewState();
}
class _RefeicoesViewState extends State<RefeicoesView> {
  late final service = RotinaService(widget.uid);
  DateTime dia = DateTime.now();
  late Stream<List<Refeicao>> refeicoes = service.observarRefeicoes(dia);
  Future<void> escolherDia() async {
    final novo = await showDatePicker(context: context, initialDate: dia,
      firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (novo != null && mounted) setState(() { dia = novo; refeicoes = service.observarRefeicoes(dia); });
  }
  Future<void> formulario([Refeicao? refeicao]) async {
    final alimentos = TextEditingController(text: refeicao?.alimentos ?? '');
    var tipo = refeicao?.tipo ?? RotinaController.tipos.first;
    var horario = TimeOfDay.fromDateTime(refeicao?.horario ?? DateTime.now());
    try {
      await abrirFormulario(context, titulo: refeicao == null ? 'Nova refeição' : 'Editar refeição',
        campos: (atualizar) => Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(initialValue: tipo, isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tipo de refeição'),
            items: RotinaController.tipos.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
            onChanged: (v) { if (v != null) atualizar(() => tipo = v); }),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () async {
            final selecionado = await showTimePicker(context: context, initialTime: horario);
            if (selecionado != null && mounted) atualizar(() => horario = selecionado);
          }, icon: const Icon(Icons.schedule), label: Text('Horário: ${horario.format(context)}')),
          const SizedBox(height: 12),
          CampoRotina(controller: alimentos, rotulo: 'Alimentos / observações', linhas: 4,
            validar: (v) => RotinaController.texto(v, max: 1000)),
        ]), salvar: () => service.salvarRefeicao(Refeicao(id: refeicao?.id ?? '', tipo: tipo,
          horario: DateTime(dia.year, dia.month, dia.day, horario.hour, horario.minute),
          alimentos: alimentos.text.trim())));
    } finally { alimentos.dispose(); }
  }
  @override
  Widget build(BuildContext context) => ConteudoPagina(child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Refeições', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const Text('Diário alimentar'), const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: escolherDia, icon: const Icon(Icons.calendar_today), label: Text(dataPorExtenso(dia))),
      const SizedBox(height: 20),
      StreamBuilder<List<Refeicao>>(stream: refeicoes, builder: (context, snap) => estadoDados(snap, (lista) => Column(children: [
        if (lista.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Nenhuma refeição registrada neste dia.')),
        for (final r in lista) Card(child: ListTile(title: Text(r.tipo),
          subtitle: Text('${TimeOfDay.fromDateTime(r.horario).format(context)} • ${r.alimentos}'),
          onTap: () => formulario(r),
          trailing: PopupMenuButton<String>(tooltip: 'Opções da refeição',
            onSelected: (v) {
              if (v == 'editar') { formulario(r); }
              else { executarExclusao(context, r.tipo, () => service.excluirRefeicao(r.id)); }
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'editar', child: Text('Editar')),
              PopupMenuItem(value: 'excluir', child: Text('Excluir'))]))),
      ]))),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: formulario, icon: const Icon(Icons.add), label: const Text('Registrar refeição')),
    ],
  ));
}
