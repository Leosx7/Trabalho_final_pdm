import 'package:flutter/material.dart';
import '../models/ficha.dart';
import '../models/exercicio.dart';
import '../models/sessao_exercicio.dart';
import '../services/rotina_service.dart';
import '../utils/mensagens.dart';
import 'components/componentes.dart';
import 'components/estado_dados.dart';

class HistoricoView extends StatefulWidget {
  final RotinaService service;
  final String fichaId, exercicioId;
  const HistoricoView({super.key, required this.service, required this.fichaId, required this.exercicioId});
  @override
  State<HistoricoView> createState() => _HistoricoViewState();
}
class _HistoricoViewState extends State<HistoricoView> {
  late final ficha = widget.service.observarFicha(widget.fichaId);
  late final historico = widget.service.observarHistorico(widget.fichaId, widget.exercicioId);
  bool ocupado = false;
  Future<void> aplicar(SessaoExercicio s, double meta) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Atualizar carga planejada?'),
      content: Text('Nova meta: $meta kg. Aplique apenas se estiver confortável com a execução.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx,false), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(ctx,true), child: const Text('Confirmar'))]));
    if (ok != true || !mounted || ocupado) return;
    setState(() => ocupado = true);
    try {
      await widget.service.aplicarProgressao(widget.fichaId, widget.exercicioId, s.id);
      if (mounted) mostrarMensagem(context, 'Carga planejada atualizada.');
    } catch (e) { if (mounted) mostrarMensagem(context, mensagemErro(e)); }
    finally { if (mounted) setState(() => ocupado = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Histórico e progressão')),
    body: ConteudoPagina(child: StreamBuilder<Ficha?>(stream: ficha, builder: (context,snap) =>
      estadoDados(snap, (f) {
        Exercicio? plano;
        for (final e in f?.exercicios ?? <Exercicio>[]) {
          if (e.id == widget.exercicioId) { plano = e; break; }
        }
        final atual = plano;
        return StreamBuilder<List<SessaoExercicio>>(stream: historico, builder: (context,snap) =>
          estadoDados(snap, (lista) {
            final ultima = lista.isEmpty ? null : lista.first;
            final meta = atual == null || ultima == null || atual.ultimaSessaoMs != ultima.dataMs ? null : ultima.sugerir(atual);
            final completas = lista.where((s) => s.completa).toList();
            final delta = completas.length < 2 ? null : completas.first.menorCarga - completas.last.menorCarga;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(atual?.nome ?? ultima?.nome ?? 'Exercício', style: Theme.of(context).textTheme.headlineMedium),
              if (atual != null) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Carga planejada: ${atual.carga} kg'),
                  if (ultima != null) Text('Última sessão: ${ultima.menorCarga}–${ultima.maiorCarga} kg'),
                  if (meta != null && ultima != null) ...[
                    Text('Meta sugerida: $meta kg', style: const TextStyle(fontWeight: FontWeight.bold)),
                    const Text('Todas as séries e repetições atingidas com técnica confirmada.'),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: ocupado ? null : () => aplicar(ultima, meta), child: const Text('Aplicar nova carga')),
                  ] else const Text('Sem nova sugestão de carga neste momento.'),
                ]))),
              if (delta != null) Card(child: Padding(padding: const EdgeInsets.all(16),
                child: Text('Evolução da menor carga entre sessões completas: ${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} kg'))),
              if (lista.isEmpty) const Text('Nenhuma sessão registrada.'),
              for (final s in lista) Card(child: ExpansionTile(
                title: Text(MaterialLocalizations.of(context).formatShortDate(s.data)),
                subtitle: Text('${s.series.length}/${s.seriesMeta} séries • ${s.menorCarga}–${s.maiorCarga} kg'),
                children: [
                  for (final serie in s.series) ListTile(dense: true, title: Text('Série ${serie.numero}'),
                    trailing: Text('${serie.repeticoes} rep. • ${serie.carga} kg')),
                  if (s.anotacao.isNotEmpty) ListTile(title: const Text('Anotação'), subtitle: Text(s.anotacao)),
                  if (s.tecnicaOk) const ListTile(dense: true, title: Text('Boa técnica confirmada pelo usuário')),
                ],
              )),
            ]);
          }));
      }))));
}
