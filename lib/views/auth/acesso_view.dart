import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../utils/mensagens.dart';
import '../../controllers/acesso_controller.dart';
import '../../utils/tema.dart';
import '../components/componentes.dart';
import 'cadastro_view.dart';
import 'recuperacao_view.dart';

class AcessoView extends StatefulWidget {
  const AcessoView({super.key});
  @override
  State<AcessoView> createState() => _AcessoViewState();
}
class _AcessoViewState extends State<AcessoView> {
  final formulario = GlobalKey<FormState>();
  final email = TextEditingController();
  final senha = TextEditingController();
  bool ocupado = false;

  Future<void> executar(Future<void> Function() acao) async {
    if (ocupado) return;
    setState(() => ocupado = true);
    try { await acao(); }
    catch (e) { if (mounted) mostrarMensagem(context, mensagemErro(e)); }
    finally { if (mounted) setState(() => ocupado = false); }
  }

  void entrar() {
    if (formulario.currentState!.validate()) {
      executar(() => AuthService().entrar(email.text, senha.text));
    }
  }

  @override
  void dispose() {
    email.dispose();
    senha.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ConteudoPagina(child: Form(key: formulario, child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        const Center(child: Marca()),
        const SizedBox(height: 16),
        const Text('treino em dia', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
        const Text('Entre na sua conta', textAlign: TextAlign.center,
          style: TextStyle(color: textoSecundario, fontSize: 16)),
        const SizedBox(height: 28),
        CampoAcesso(rotulo: 'E-mail', dica: 'voce@email.com',
          controlador: email, teclado: TextInputType.emailAddress,
          validar: AcessoController.validarEmail),
        CampoAcesso(rotulo: 'Senha', dica: 'Sua senha', controlador: senha,
          senha: true, validar: AcessoController.validarSenha),
        Align(alignment: Alignment.centerRight,
          child: TextButton(onPressed: ocupado ? null : () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const RecuperacaoView())),
            child: const Text('Esqueci minha senha'))),
        FilledButton(onPressed: ocupado ? null : entrar, child: const Text('Entrar')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: ocupado ? null : () => executar(() => AuthService().entrarGoogle()),
          child: const Text('G   Continuar com Google')),
        TextButton(onPressed: ocupado ? null : () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const CadastroView())),
          child: const Text('Criar uma conta')),
        if (ocupado) const Center(child: CircularProgressIndicator()),
      ],
    ))),
  );
}
