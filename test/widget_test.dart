import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/views/auth/acesso_view.dart';
import 'package:treino_em_dia/utils/tema.dart';

void main() {
  testWidgets('Validação do login sem acessar Firebase', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: criarTema(), home: const AcessoView()));
    final entrar = find.widgetWithText(FilledButton, 'Entrar');
    await tester.ensureVisible(entrar);
    await tester.tap(entrar);
    await tester.pumpAndSettle();
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(find.text('Visualizar protótipo sem login'), findsNothing);
  });
}
