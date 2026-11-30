import 'package:flutter/material.dart';
import '../../utils/mensagens.dart';

Widget estadoDados<T>(AsyncSnapshot<T> snapshot, Widget Function(T dados) construir) {
  if (snapshot.hasError) return Padding(padding: const EdgeInsets.all(24),
    child: Text(mensagemErro(snapshot.error!), textAlign: TextAlign.center));
  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
    return const Center(child: Padding(padding: EdgeInsets.all(24),
      child: CircularProgressIndicator()));
  }
  return construir(snapshot.data as T);
}
