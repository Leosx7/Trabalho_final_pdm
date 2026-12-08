import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/mensagens.dart';
import '../../controllers/acesso_controller.dart';
import '../../utils/tema.dart';
import '../components/componentes.dart';

class RecuperacaoView extends StatefulWidget {
  const RecuperacaoView({super.key});
  @override
  State<RecuperacaoView> createState() => _RecuperacaoViewState();
}
class _RecuperacaoViewState extends State<RecuperacaoView> {
  final formulario = GlobalKey<FormState>();
  final email = TextEditingController();
  bool ocupado = false;
  Future<void> enviarLink() async {
    if (ocupado || !formulario.currentState!.validate()) return;
    setState(() => ocupado = true);
    try {
      await AuthService().recuperar(email.text);
      if (mounted) mostrarMensagem(context, 'Se houver uma conta, será enviado um link de recuperação.');
    } catch (erro) {
      if (mounted) mostrarMensagem(context, mensagemErro(erro));
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }
  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recuperar senha')),
    body: ConteudoPagina(child: Form(key: formulario, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Center(child: Icon(Icons.lock_reset, size: 72, color: verdePrincipal)),
        const SizedBox(height: 24),
        const Text('Esqueceu a senha?', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Informe seu e-mail para redefinir sua senha.',
          textAlign: TextAlign.center, style: TextStyle(color: textoSecundario)),
        const SizedBox(height: 32),
        CampoAcesso(rotulo: 'E-mail', dica: 'voce@email.com', controlador: email,
          teclado: TextInputType.emailAddress, validar: AcessoController.validarEmail),
        if (ocupado) const Center(child: CircularProgressIndicator()),
        FilledButton(onPressed: ocupado ? null : enviarLink, child: const Text('Enviar link')),
        TextButton(onPressed: ocupado ? null : () => Navigator.pop(context),
          child: const Text('Voltar para o login')),
      ],
    ))),
  );
}
