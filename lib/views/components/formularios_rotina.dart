import 'package:flutter/material.dart';
import '../../utils/mensagens.dart';

class CampoRotina extends StatelessWidget {
  final TextEditingController controller;
  final String rotulo;
  final String? Function(String?) validar;
  final TextInputType teclado;
  final int linhas;
  const CampoRotina({super.key, required this.controller, required this.rotulo,
    required this.validar, this.teclado = TextInputType.text, this.linhas = 1});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(controller: controller, validator: validar,
      keyboardType: teclado, maxLines: linhas,
      decoration: InputDecoration(labelText: rotulo)),
  );
}

Future<void> abrirFormulario(BuildContext context, {required String titulo,
  required Widget Function(StateSetter atualizar) campos,
  required Future<void> Function() salvar}) async {
  final chave = GlobalKey<FormState>();
  bool ocupado = false;
  String? erro;
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = DialogRoute<void>(context: context, barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) =>
      PopScope(canPop: !ocupado, child: AlertDialog(
        title: Text(titulo), scrollable: true,
        content: SizedBox(width: 360, child: Form(key: chave, child: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [campos(atualizar),
            if (erro != null) Text(erro!, style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
            if (ocupado) const LinearProgressIndicator()],
        ))),
        actions: [
          TextButton(onPressed: ocupado ? null : () => Navigator.pop(ctx),
            child: const Text('Cancelar')),
          TextButton(onPressed: ocupado ? null : () async {
            if (!chave.currentState!.validate()) return;
            atualizar(() { ocupado = true; erro = null; });
            try {
              await salvar();
              if (ctx.mounted) Navigator.pop(ctx);
            } catch (e) {
              if (ctx.mounted) atualizar(() { ocupado = false; erro = mensagemErro(e); });
            }
          }, child: const Text('Salvar')),
        ],
      ))));
  await navigator.push(route);
  await route.completed;
}
Future<void> executarExclusao(BuildContext context, String nome, Future<void> Function() excluir) async {
  if (!await confirmarExclusao(context, nome) || !context.mounted) return;
  try {
    await excluir();
    if (context.mounted) mostrarMensagem(context, 'Registro excluído.');
  } catch (e) {
    if (context.mounted) mostrarMensagem(context, mensagemErro(e));
  }
}
