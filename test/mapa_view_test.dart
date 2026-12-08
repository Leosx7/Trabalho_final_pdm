import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/config/maps_config.dart';
import 'package:treino_em_dia/views/mapa_view.dart';

void main() {
  testWidgets('demonstração permite buscar e calcular sem SDK real', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(
      body: MapaView(config: MapsConfig(demonstracao: true)),
    )));
    await tester.tap(find.text('Usar origem fictícia'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'academia');
    await tester.ensureVisible(find.text('Buscar'));
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Academia Exemplo (simulada)'));
    await tester.tap(find.text('Academia Exemplo (simulada)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Calcular rota'));
    await tester.tap(find.text('Calcular rota'));
    await tester.pumpAndSettle();
    expect(find.text('Rota simulada'), findsOneWidget);
  });
}
