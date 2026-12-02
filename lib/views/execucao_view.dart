import 'dart:async';
import 'package:flutter/material.dart';
import '../models/exercicio.dart';
import '../models/sessao_exercicio.dart';
import '../services/rotina_service.dart';
import '../controllers/rotina_controller.dart';
import '../controllers/detalhes_rotina_controller.dart';
import '../utils/mensagens.dart';
import 'components/componentes.dart';
import 'historico_view.dart';

class ExecucaoView extends StatefulWidget {
  final RotinaService service;
  final String fichaId;
  final Exercicio exercicio;
  const ExecucaoView({super.key, required this.service, required this.fichaId, required this.exercicio});
  @override
  State<ExecucaoView> createState() => _ExecucaoViewState();
}
class _ExecucaoViewState extends State<ExecucaoView> {
  final form = GlobalKey<FormState>();
  final nota = TextEditingController();
  late final e = widget.exercicio;
  late final id = widget.service.novoIdSessao();
  late final reps = List.generate(e.series, (_) => TextEditingController(text: e.repeticoes.toString()));
  late final cargas = List.generate(e.series, (_) => TextEditingController(text: e.carga.toString()));
  late final feitas = List.filled(e.series, false);
  bool tecnica = false, ocupado = false;
  Timer? timer;
  int restante = 0;

  void iniciarDescanso() {
    timer?.cancel();
    setState(() => restante = e.descanso);
    if (restante == 0) return;
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => restante--);
      if (restante <= 0) t.cancel();
    });
  }
  Future<void> salvar() async {
    if (ocupado || !form.currentState!.validate()) return;
    if (!feitas.contains(true)) { mostrarMensagem(context, 'Marque pelo menos uma série realizada.'); return; }
    final sessao = SessaoExercicio(id: id, fichaId: widget.fichaId, exercicioId: e.id,
      nome: e.nome, dataMs: DateTime.now().millisecondsSinceEpoch,
      seriesMeta: e.series, repsMeta: e.repeticoes, cargaMeta: e.carga,
      tecnicaOk: tecnica, anotacao: nota.text.trim(), series: [
        for (var i = 0; i < e.series; i++)
          if (feitas[i]) SerieRealizada(i + 1, int.parse(reps[i].text.trim()), RotinaController.numero(cargas[i].text)!),
      ]);
    setState(() => ocupado = true);
    try {
      await widget.service.registrarSessao(sessao);
      if (!mounted) return;
      mostrarMensagem(context, 'Sessão registrada!');
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HistoricoView(
        service: widget.service, fichaId: widget.fichaId, exercicioId: e.id)));
    } catch (erro) {
      if (mounted) mostrarMensagem(context, mensagemErro(erro));
    } finally { if (mounted) setState(() => ocupado = false); }
  }
  @override
  void dispose() {
    timer?.cancel();
    for (final c in [...reps, ...cargas, nota]) { c.dispose(); }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: !ocupado, child: Scaffold(
    appBar: AppBar(title: Text(e.nome)),
    body: ConteudoPagina(child: Form(key: form, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Text('Meta: ${e.series} × ${e.repeticoes} • ${e.carga} kg\nDescanso: ${e.descanso} s'))),
      if (e.observacoes.isNotEmpty) Text(e.observacoes),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: ocupado ? null : iniciarDescanso,
        icon: const Icon(Icons.timer_outlined),
        label: Text(restante > 0 ? 'Descanso: ${restante ~/ 60}:${(restante % 60).toString().padLeft(2,'0')}' : 'Iniciar descanso')),
      const SizedBox(height: 12),
      Text('${feitas.where((v) => v).length}/${e.series} séries realizadas'),
      for (var i = 0; i < e.series; i++) Card(child: Padding(
        padding: const EdgeInsets.all(12), child: Column(children: [
          CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text('Série ${i + 1}'), value: feitas[i],
            onChanged: ocupado ? null : (v) {
              setState(() => feitas[i] = v ?? false);
              if (v == true) iniciarDescanso();
            }),
          Row(children: [
            Expanded(child: TextFormField(controller: reps[i], enabled: !ocupado, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Repetições'),
              validator: (v) => feitas[i] ? RotinaController.inteiro(v) : null)),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: cargas[i], enabled: !ocupado, keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Carga (kg)'),
              validator: (v) => feitas[i] ? RotinaController.carga(v) : null)),
          ]),
        ]))),
      CheckboxListTile(value: tecnica, onChanged: ocupado ? null : (v) => setState(() => tecnica = v ?? false),
        title: const Text('Completei com boa técnica e sem dor')),
      TextFormField(controller: nota, enabled: !ocupado, maxLines: 3,
        validator: DetalhesRotinaController.textoOpcional,
        decoration: const InputDecoration(labelText: 'Anotação da sessão (opcional)')),
      const SizedBox(height: 12),
      if (e.incremento > 0) Text('Se atingir todas as metas com boa técnica, poderá revisar uma sugestão de +${e.incremento} kg.'),
      const SizedBox(height: 12),
      FilledButton(onPressed: ocupado ? null : salvar, child: Text(ocupado ? 'Salvando...' : 'Salvar sessão')),
      TextButton(onPressed: ocupado ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
        HistoricoView(service: widget.service, fichaId: widget.fichaId, exercicioId: e.id))), child: const Text('Histórico e progressão')),
    ]))),
  ));
}
