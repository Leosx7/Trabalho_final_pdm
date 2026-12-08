import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/controllers/mapa_controller.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service_mock.dart';

void main() {
  test('busca, seleção e rota simulada', () async {
    final c = MapaController(
      service: const MapaServiceMock(),
      localizar: () async => CoordenadaMapa(0, 0),
    );
    addTearDown(c.dispose);
    c.definirOrigem(MapaController.centroInicial);
    await c.buscar('academia');
    c.selecionarLocal(c.resultado!.locais.single);
    expect(c.podeCalcular, isTrue);
    await c.calcularRota();
    expect(c.rota?.simulado, isTrue);
    c.definirModo(ModoTransporte.aPe);
    expect(c.rota, isNull);
    await c.calcularRota();
    expect(c.rota?.duracaoSegundos, 900);
    c.limparDestino();
    expect(c.podeCalcular, isFalse);
    expect(c.rota, isNull);
  });

  test('localização tardia não substitui origem manual', () async {
    final pendente = Completer<CoordenadaMapa>();
    final c = MapaController(
      service: const MapaServiceMock(),
      localizar: () => pendente.future,
    );
    addTearDown(c.dispose);
    final futuro = c.usarLocalizacao();
    final manual = CoordenadaMapa(1, 2);
    c.definirOrigem(manual);
    pendente.complete(CoordenadaMapa(3, 4));
    await futuro;
    expect(c.origem, manual);
    expect(c.localizando, isFalse);
  });

  test('consulta inválida exibe erro', () async {
    final c = MapaController(
      service: const MapaServiceMock(),
      localizar: () async => CoordenadaMapa(0, 0),
    );
    addTearDown(c.dispose);
    await c.buscar('a');
    expect(c.erroBusca, isNotNull);
    expect(c.buscando, isFalse);
  });
}
