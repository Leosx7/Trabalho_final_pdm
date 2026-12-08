import 'package:flutter/material.dart';
import '../controllers/rotina_controller.dart';
import '../controllers/detalhes_rotina_controller.dart';
import '../models/refeicao.dart';
import '../services/rotina_service.dart';
import '../utils/formatadores.dart';
import '../utils/mensagens.dart';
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
  void mudarDia(DateTime novo) {
    if (novo.year < 2000 || novo.year > 2100) return;
    setState(() { dia = novo; refeicoes = service.observarRefeicoes(dia); });
  }
  Future<void> escolherDia() async {
    final novo = await showDatePicker(context: context, initialDate: dia,
      firstDate: DateTime(2000), lastDate: DateTime(2100,12,31));
    if (novo != null && mounted) mudarDia(novo);
  }
  void abrir([Refeicao? r]) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => FormRefeicao(service: service, dia: dia, refeicao: r)));
  }
  @override
  Widget build(BuildContext context) => ConteudoPagina(child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Refeições', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const Text('Diário alimentar'), const SizedBox(height: 12),
      Row(children: [
        IconButton(onPressed: () => mudarDia(DateTime(dia.year,dia.month,dia.day-1)), icon: const Icon(Icons.chevron_left), tooltip: 'Dia anterior'),
        Expanded(child: OutlinedButton(onPressed: escolherDia, child: Text(dataPorExtenso(dia), textAlign: TextAlign.center))),
        IconButton(onPressed: () => mudarDia(DateTime(dia.year,dia.month,dia.day+1)), icon: const Icon(Icons.chevron_right), tooltip: 'Dia seguinte'),
      ]),
      const SizedBox(height: 12),
      StreamBuilder<List<Refeicao>>(key: ValueKey(dia), stream: refeicoes, builder: (context, snap) => estadoDados(snap, (lista) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Card(child: ListTile(leading: const Icon(Icons.analytics_outlined), title: const Text('Resumo do dia'),
          subtitle: Text('${lista.where((r) => r.consumida).length}/${lista.length} refeições consumidas'),
          trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => ResumoRefeicoes(service: service, dia: dia))))),
        if (lista.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Nenhuma refeição registrada neste dia.')),
        for (final r in lista) Card(child: ListTile(
          leading: Icon(r.consumida ? Icons.check_circle_outline : Icons.restaurant),
          title: Text(r.tipo),
          subtitle: Text('${TimeOfDay.fromDateTime(r.horario).format(context)} • ${r.consumida ? 'Consumida' : 'Planejada'}\n${r.alimentos}${r.aguaMl > 0 ? '\nÁgua: ${r.aguaMl} ml' : ''}', maxLines: 4, overflow: TextOverflow.ellipsis),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetalheRefeicao(service: service, refeicao: r))),
          trailing: PopupMenuButton<String>(tooltip: 'Opções da refeição',
            onSelected: (v) {
              if (v == 'editar') { abrir(r); }
              else { executarExclusao(context, r.tipo, () => service.excluirRefeicao(r.id)); }
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'editar', child: Text('Editar')),
              PopupMenuItem(value: 'excluir', child: Text('Excluir'))]))),
      ]))),
      const SizedBox(height: 20),
      FilledButton.icon(onPressed: abrir, icon: const Icon(Icons.add), label: const Text('Registrar refeição')),
    ],
  ));
}

class FormRefeicao extends StatefulWidget {
  final RotinaService service;
  final DateTime dia;
  final Refeicao? refeicao;
  const FormRefeicao({super.key, required this.service, required this.dia, this.refeicao});
  @override
  State<FormRefeicao> createState() => _FormRefeicaoState();
}
class _FormRefeicaoState extends State<FormRefeicao> {
  final form = GlobalKey<FormState>();
  late final r = widget.refeicao;
  late String tipo = r?.tipo ?? RotinaController.tipos.first;
  late TimeOfDay horario = TimeOfDay.fromDateTime(r?.horario ?? DateTime.now());
  late bool consumida = r?.consumida ?? true;
  late final agua = TextEditingController(text: (r?.aguaMl ?? 0).toString());
  late final kcal = TextEditingController(text: r?.calorias?.toString() ?? '');
  late final notas = TextEditingController(text: r?.observacoes ?? '');
  late final nomes = <TextEditingController>[
    if (r != null && r!.itens.isNotEmpty) for (final i in r!.itens) TextEditingController(text: i.nome)
    else TextEditingController(text: r?.alimentos ?? ''),
  ];
  late final quantidades = <TextEditingController>[
    if (r != null && r!.itens.isNotEmpty) for (final i in r!.itens) TextEditingController(text: i.quantidade)
    else TextEditingController(),
  ];
  final removidos = <TextEditingController>[];
  bool ocupado = false;
  void adicionar() => setState(() { nomes.add(TextEditingController()); quantidades.add(TextEditingController()); });
  void remover(int i) => setState(() { removidos.add(nomes.removeAt(i)); removidos.add(quantidades.removeAt(i)); });
  Future<void> salvar() async {
    if (ocupado || !form.currentState!.validate()) return;
    final itens = [for (var i=0;i<nomes.length;i++) ItemAlimentar(nomes[i].text.trim(), quantidades[i].text.trim())];
    final texto = itens.map((i) => i.descricao).join(', ');
    if (texto.length > 1000) { mostrarMensagem(context,'Use até 1000 caracteres nos alimentos.'); return; }
    final d = widget.dia;
    setState(() => ocupado = true);
    try {
      await widget.service.salvarRefeicao(Refeicao(id: r?.id ?? '', tipo: tipo,
        horario: DateTime(d.year,d.month,d.day,horario.hour,horario.minute),
        alimentos: texto, itens: itens, aguaMl: int.parse(agua.text.trim()),
        calorias: int.tryParse(kcal.text.trim()), observacoes: notas.text.trim(), consumida: consumida));
      if (mounted) Navigator.pop(context);
    } catch (e) { if (mounted) mostrarMensagem(context,mensagemErro(e)); }
    finally { if (mounted) setState(() => ocupado = false); }
  }
  @override
  void dispose() {
    for (final c in [...nomes,...quantidades,...removidos,agua,kcal,notas]) { c.dispose(); }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => PopScope(canPop: !ocupado, child: Scaffold(
    appBar: AppBar(title: Text(r == null ? 'Nova refeição' : 'Editar refeição')),
    body: ConteudoPagina(child: Form(key: form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<String>(initialValue: tipo, isExpanded: true,
        decoration: const InputDecoration(labelText: 'Tipo de refeição'),
        items: RotinaController.tipos.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
        onChanged: ocupado ? null : (v) { if (v != null) setState(() => tipo = v); }),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: ocupado ? null : () async {
        final h = await showTimePicker(context: context, initialTime: horario);
        if (h != null && mounted) setState(() => horario = h);
      }, icon: const Icon(Icons.schedule), label: Text('Horário: ${horario.format(context)}')),
      const SizedBox(height: 16),
      const Text('Alimentos e quantidades', style: TextStyle(fontWeight: FontWeight.bold)),
      for (var i=0;i<nomes.length;i++) Padding(key: ObjectKey(nomes[i]), padding: const EdgeInsets.only(top: 12), child: Row(children: [
        Expanded(flex: 3, child: TextFormField(controller: nomes[i], enabled: !ocupado,
          decoration: const InputDecoration(labelText: 'Alimento'),
          validator: (v) => RotinaController.texto(v,max: 1000))),
        const SizedBox(width: 8),
        Expanded(flex: 2, child: TextFormField(controller: quantidades[i], enabled: !ocupado,
          decoration: const InputDecoration(labelText: 'Qtd. (ex. 150 g)'),
          validator: (v) => DetalhesRotinaController.textoOpcional(v,max: 80))),
        if (nomes.length > 1) IconButton(onPressed: ocupado ? null : () => remover(i),
          icon: const Icon(Icons.close), tooltip: 'Remover alimento'),
      ])),
      TextButton.icon(onPressed: ocupado || nomes.length >= 30 ? null : adicionar, icon: const Icon(Icons.add), label: const Text('Adicionar alimento')),
      CampoRotina(controller: agua, rotulo: 'Água (ml)', teclado: TextInputType.number,
        validar: (v) => DetalhesRotinaController.inteiro(v,min: 0,max: 10000)),
      CampoRotina(controller: kcal, rotulo: 'Calorias informadas (kcal, opcional)', teclado: TextInputType.number,
        validar: (v) => DetalhesRotinaController.inteiro(v,min: 0,max: 10000,opcional: true)),
      CampoRotina(controller: notas, rotulo: 'Observações (opcional)', linhas: 3, validar: DetalhesRotinaController.textoOpcional),
      SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Refeição já consumida'),
        value: consumida, onChanged: ocupado ? null : (v) => setState(() => consumida = v)),
      FilledButton(onPressed: ocupado ? null : salvar, child: Text(ocupado ? 'Salvando...' : 'Salvar refeição')),
    ]))),
  ));
}

class DetalheRefeicao extends StatefulWidget {
  final RotinaService service;
  final Refeicao refeicao;
  const DetalheRefeicao({super.key,required this.service,required this.refeicao});
  @override
  State<DetalheRefeicao> createState() => _DetalheRefeicaoState();
}
class _DetalheRefeicaoState extends State<DetalheRefeicao> {
  late final registros = widget.service.observarRefeicoes(widget.refeicao.horario);
  bool ocupado = false;
  Future<void> marcar(Refeicao r) async {
    setState(() => ocupado = true);
    try { await widget.service.marcarConsumida(r.id,!r.consumida); }
    catch(e) { if (mounted) mostrarMensagem(context,mensagemErro(e)); }
    finally { if (mounted) setState(() => ocupado = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.refeicao.tipo)),
    body: ConteudoPagina(child: StreamBuilder<List<Refeicao>>(stream: registros,builder: (context,snap) => estadoDados(snap,(lista) {
      final matches = lista.where((r) => r.id == widget.refeicao.id);
      if (matches.isEmpty) return const Text('Refeição excluída.');
      final r = matches.first;
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${dataPorExtenso(r.horario)} • ${TimeOfDay.fromDateTime(r.horario).format(context)}'),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const Icon(Icons.restaurant),
          title: Text(r.consumida ? 'Consumida' : 'Planejada'),
          subtitle: Text('${r.itens.isEmpty ? 'Registro anterior' : '${r.itens.length} alimentos'}${r.calorias == null ? '' : ' • ${r.calorias} kcal informadas'}'))),
        const SizedBox(height: 12), const Text('Alimentos e quantidades',style: TextStyle(fontWeight: FontWeight.bold)),
        if (r.itens.isEmpty) Text(r.alimentos) else for (final i in r.itens) ListTile(title: Text(i.nome),trailing: Text(i.quantidade)),
        Card(child: ListTile(leading: const Icon(Icons.water_drop_outlined),title: Text('Água: ${r.aguaMl} ml'))),
        if (r.observacoes.isNotEmpty) Card(child: ListTile(title: const Text('Observações'),subtitle: Text(r.observacoes))),
        const SizedBox(height: 16),
        FilledButton(onPressed: ocupado ? null : () => marcar(r),child: Text(r.consumida ? 'Marcar como planejada' : 'Marcar como consumida')),
        TextButton(onPressed: ocupado ? null : () => Navigator.push(context,MaterialPageRoute(builder: (_) => FormRefeicao(service: widget.service,dia:r.horario,refeicao:r))),child: const Text('Editar refeição')),
      ]);
    }))));
}

class ResumoRefeicoes extends StatefulWidget {
  final RotinaService service;
  final DateTime dia;
  const ResumoRefeicoes({super.key,required this.service,required this.dia});
  @override
  State<ResumoRefeicoes> createState() => _ResumoRefeicoesState();
}
class _ResumoRefeicoesState extends State<ResumoRefeicoes> {
  late final registros = widget.service.observarRefeicoes(widget.dia);
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Resumo do dia')),
    body: ConteudoPagina(child: StreamBuilder<List<Refeicao>>(stream: registros,builder: (context,snap) => estadoDados(snap,(lista) {
      final consumidas = lista.where((r) => r.consumida).toList();
      final agua = consumidas.fold<int>(0,(s,r) => s+r.aguaMl);
      final comCalorias = consumidas.where((r) => r.calorias != null).toList();
      final calorias = comCalorias.fold<int>(0,(s,r) => s+r.calorias!);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(dataPorExtenso(widget.dia)),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const Icon(Icons.restaurant),title: Text('${lista.length} refeições registradas'),subtitle: Text('${consumidas.length} consumidas'))),
        Card(child: ListTile(leading: const Icon(Icons.water_drop_outlined),title: Text('Água registrada: $agua ml'),subtitle: const Text('Somente refeições consumidas'))),
        Card(child: ListTile(leading: const Icon(Icons.local_fire_department_outlined),
          title: Text(comCalorias.isEmpty ? 'Calorias não informadas' : '$calorias kcal informadas'),
          subtitle: Text('${comCalorias.length}/${consumidas.length} refeições com calorias; não é estimativa automática.'))),
        const SizedBox(height: 12),
        const Text('Observações do dia',style: TextStyle(fontWeight: FontWeight.bold)),
        if (!lista.any((r) => r.observacoes.isNotEmpty)) const Text('Nenhuma observação registrada.'),
        for (final r in lista.where((r) => r.observacoes.isNotEmpty)) Card(child: ListTile(title: Text(r.tipo),subtitle: Text(r.observacoes))),
      ]);
    }))));
}
