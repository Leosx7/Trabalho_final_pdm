import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:treino_em_dia/utils/tema.dart';
import 'package:treino_em_dia/views/mapa_view.dart';

Future<void> abrir(WidgetTester tester, MapaView view) async {
  await tester.pumpWidget(MaterialApp(
    theme: criarTema(),
    home: Scaffold(body: view),
  ));
  await tester.pumpAndSettle();
}

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem configuração, mostra aviso e não instancia GoogleMap',
      (tester) async {
    await abrir(tester, const MapaView(
      demonstracao: false, mapsConfigurado: false, usarEmuladores: false,
    ));
    expect(find.textContaining('MAPS_DEMO=true'), findsOneWidget);
    expect(find.byType(GoogleMap), findsNothing);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('demonstração tem prioridade mesmo com Maps configurado',
      (tester) async {
    await abrir(tester, const MapaView(
      demonstracao: true, mapsConfigurado: true, usarEmuladores: false,
    ));
    expect(find.textContaining('Modo demonstração:'), findsOneWidget);
    expect(find.byType(GoogleMap), findsNothing);

    final campo = find.byType(TextField);
    await tester.ensureVisible(campo);
    await tester.enterText(campo, 'ab');
    await tocar(tester, find.text('Pesquisar'));
    expect(find.text('Digite entre 3 e 150 caracteres.'), findsOneWidget);
    await tester.ensureVisible(campo);
    await tester.enterText(campo, 'academia');
    await tocar(tester, find.text('Pesquisar'));
    expect(find.text('Resultados fictícios'), findsOneWidget);
    await tocar(tester, find.text('Academia Exemplo (simulada)'));
    await tocar(tester, find.text('Usar origem fictícia'));
    await tocar(tester, find.text('Traçar rota'));
    expect(find.text('Resultado com dados simulados'), findsOneWidget);
    expect(find.text('Distância: 1,2 km'), findsOneWidget);
    expect(find.text('Duração: 4 min'), findsOneWidget);
    await tocar(tester, find.text('A pé'));
    expect(find.text('Resultado com dados simulados'), findsNothing);
    await tocar(tester, find.text('Traçar rota'));
    expect(find.text('Duração: 15 min'), findsOneWidget);
    await tocar(tester, find.byTooltip('Limpar Origem'));
    expect(find.text('Resultado com dados simulados'), findsNothing);
    expect(find.byType(GoogleMap), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
