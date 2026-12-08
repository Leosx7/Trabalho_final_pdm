import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/material.dart';

String mensagemErro(Object erro) {
  if (erro is FirebaseAuthException) {
    switch (erro.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
      case 'invalid-login-credentials': return 'E-mail ou senha inválidos.';
      case 'email-already-in-use': return 'Este e-mail já está cadastrado.';
      case 'weak-password': return 'Escolha uma senha mais forte.';
      case 'invalid-email': return 'Informe um e-mail válido.';
      case 'network-request-failed': return 'Confira sua conexão e tente novamente.';
      case 'too-many-requests': return 'Muitas tentativas. Tente novamente mais tarde.';
      case 'popup-closed-by-user': return 'Login com Google cancelado.';
      case 'operation-not-allowed': return 'Provedor de login ainda não habilitado.';
      case 'unauthorized-domain': return 'Autorize o domínio no Firebase Authentication.';
    }
    return 'Não foi possível concluir o acesso. Confira a configuração e tente novamente.';
  }
  if (erro is FirebaseException && erro.code == 'permission-denied') {
    return 'Você não tem permissão. Confira as regras do Firestore.';
  }
  if (erro is StateError) return 'Não foi possível modificar o registro.';
  return 'Não foi possível concluir a operação. Tente novamente.';
}
void mostrarMensagem(BuildContext context, String mensagem) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
}
Future<bool> confirmarExclusao(BuildContext context, String nome) async {
  return await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
    title: const Text('Confirmar exclusão'),
    content: Text('Excluir $nome? Esta ação não pode ser desfeita.'),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir')),
    ],
  )) ?? false;
}
