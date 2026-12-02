import 'package:flutter/material.dart';
import '../controllers/rotina_controller.dart';
import '../controllers/detalhes_rotina_controller.dart';
import 'execucao_view.dart';
import 'historico_view.dart';
import '../models/exercicio.dart';
import '../models/ficha.dart';
import '../services/rotina_service.dart';
import 'components/componentes.dart';
import 'components/estado_dados.dart';
import 'components/formularios_rotina.dart';

class FichaView extends StatefulWidget {
  final String uid, fichaId;
  const FichaView({super.key, required this.uid, required this.fichaId});
  @override
  State<FichaView> createState() => _FichaViewState();
}
class _FichaViewState extends State<FichaView> {
  late final service = RotinaService(widget.uid);
  late final ficha = service.observarFicha(widget.fichaId);
  Future<void> formulario([Exercicio? exercicio]) async {
    final nome = TextEditingController(text: exercicio?.nome ?? '');
    final series = TextEditingController(text: exercicio?.series.toString() ?? '3');
    final repeticoes = TextEditingController(text: exercicio?.repeticoes.toString() ?? '10');
    final carga = TextEditingController(text: exercicio?.carga.toString() ?? '0');
    final descanso = TextEditingController(text: (exercicio?.descanso ?? 60).toString());
    final observacoes = TextEditingController(text: exercicio?.observacoes ?? '');
    final incremento = TextEditingController(text: (exercicio?.incremento ?? 0).toString());
    final id = exercicio?.id ?? service.novoIdExercicio();
    try {
      await abrirFormulario(context, titulo: exercicio == null ? 'Novo exercício' : 'Editar exercício',
        campos: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
          CampoRotina(controller: nome, rotulo: 'Nome', validar: RotinaController.texto),
          CampoRotina(controller: series, rotulo: 'Séries', validar: (v) => DetalhesRotinaController.inteiro(v, min: 1, max: 30), teclado: TextInputType.number),
          CampoRotina(controller: repeticoes, rotulo: 'Repetições', validar: RotinaController.inteiro, teclado: TextInputType.number),
          CampoRotina(controller: carga, rotulo: 'Carga (kg)', validar: RotinaController.carga,
            teclado: const TextInputType.numberWithOptions(decimal: true)),
          CampoRotina(controller: descanso, rotulo: 'Descanso (s)', teclado: TextInputType.number,
            validar: (v) => DetalhesRotinaController.inteiro(v, min: 0, max: 3600)),
          CampoRotina(controller: incremento, rotulo: 'Incremento de carga (kg; 0 = desativado)',
            teclado: const TextInputType.numberWithOptions(decimal: true), validar: DetalhesRotinaController.incremento),
          CampoRotina(controller: observacoes, rotulo: 'Observações (opcional)', linhas: 3,
            validar: DetalhesRotinaController.textoOpcional),
        ]), salvar: () => service.salvarExercicio(widget.fichaId,
          Exercicio(id: id, nome: nome.text.trim(), series: int.parse(series.text.trim()),
            repeticoes: int.parse(repeticoes.text.trim()), carga: RotinaController.numero(carga.text)!, descanso: int.parse(descanso.text.trim()), observacoes: observacoes.text.trim(), incremento: RotinaController.numero(incremento.text)!),
          editar: exercicio != null));
    } finally { nome.dispose(); series.dispose(); repeticoes.dispose(); carga.dispose(); descanso.dispose(); observacoes.dispose(); incremento.dispose(); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Detalhes da ficha')),
    body: ConteudoPagina(child: StreamBuilder<Ficha?>(stream: ficha, builder: (context, snap) => estadoDados(snap, (dados) {
      if (dados == null) return const Text('Esta ficha foi excluída.');
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(dados.titulo, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
        Text(dados.grupo, style: const TextStyle(fontSize: 18)),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${dados.exercicios.length} exercícios na ficha'),
          if (dados.objetivo.isNotEmpty) Text('Objetivo: ${dados.objetivo}'),
          if (dados.minutos > 0) Text('Duração estimada: ${dados.minutos} min'),
        ]))), const SizedBox(height: 20),
        if (dados.exercicios.isEmpty) const Text('Adicione seus exercícios abaixo.'),
        for (final e in dados.exercicios) Card(child: ListTile(title: Text(e.nome),
          subtitle: Text('${e.series} × ${e.repeticoes} rep. • ${e.carga} kg\nDescanso: ${e.descanso} s${e.ultimaCarga == null ? '' : '\nÚltima carga: ${e.ultimaCarga} kg'}${e.ultimaSessaoMs != null && DateUtils.isSameDay(DateTime.fromMillisecondsSinceEpoch(e.ultimaSessaoMs!), DateTime.now()) ? (e.ultimoCompleto ? '\nConcluído hoje' : '\nRegistro parcial hoje') : ''}'),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExecucaoView(service: service, fichaId: widget.fichaId, exercicio: e))),
          trailing: PopupMenuButton<String>(tooltip: 'Opções do exercício',
            onSelected: (v) {
              if (v == 'editar') { formulario(e); }
              else if (v == 'historico') { Navigator.push(context, MaterialPageRoute(builder: (_) => HistoricoView(service: service, fichaId: widget.fichaId, exercicioId: e.id))); }
              else { executarExclusao(context, e.nome, () => service.excluirExercicio(widget.fichaId, e.id)); }
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'editar', child: Text('Editar')),
              PopupMenuItem(value: 'historico', child: Text('Histórico e progressão')),
              PopupMenuItem(value: 'excluir', child: Text('Excluir'))]))),
        const SizedBox(height: 20),
        FilledButton.icon(onPressed: dados.exercicios.length >= 60 ? null : formulario,
          icon: const Icon(Icons.add), label: const Text('Adicionar exercício')),
        if (dados.exercicios.length >= 60) const Text('Limite de 60 exercícios por ficha atingido.'),
      ]);
    }))));
}
