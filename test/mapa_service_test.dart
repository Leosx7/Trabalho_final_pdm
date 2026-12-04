import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:treino_em_dia/models/local_academia.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_mock.dart';

const origem = LatLng(-5, -42);
const destino = LatLng(-6, -42);
const polyline = '_p~iF~ps|U_ulLnnqC';
final local = <String, Object>{
  'id': 'p1', 'nome': 'Academia fictícia', 'endereco': 'Rua fictícia',
  'lat': -5, 'lng': -42,
};

void main() {
  test('serviço envia consulta no contrato callable e interpreta resposta', () async {
    final service = MapaService(chamar: (nome, argumentos) async {
      expect(nome, 'buscarLocais');
      expect(argumentos, {
        'texto': 'academia',
        'centro': {'lat': -5.0, 'lng': -42.0},
      });
      return {'locais': [local], 'simulado': true};
    });
    final resultado = await service.buscarLocais(' academia ', origem);
    expect(resultado.simulado, isTrue);
    expect(resultado.locais.single.posicao, origem);
    expect(() => resultado.locais.clear(), throwsUnsupportedError);
  });

  test('serviço envia origem, destino e modalidade', () async {
    final service = MapaService(chamar: (nome, argumentos) async {
      expect(nome, 'calcularRota');
      expect(argumentos, {
        'origem': {'lat': -5.0, 'lng': -42.0},
        'destino': {'lat': -6.0, 'lng': -42.0},
        'modo': 'WALK',
      });
      return {'distancia': 1200, 'duracao': 900, 'polyline': polyline,
        'simulado': false};
    });
    final rota = await service.calcularRota(origem, destino, ModoTransporte.aPe);
    expect(rota.distanciaMetros, 1200);
    expect(rota.duracaoSegundos, 900);
    expect(rota.simulado, isFalse);
    expect(rota.pontos, const [LatLng(38.5, -120.2), LatLng(40.7, -120.95)]);
  });

  test('mapeia erro Firebase sem propagar detalhes', () async {
    final service = MapaService(chamar: (_, _) async {
      throw FirebaseFunctionsException(code: 'permission-denied',
          message: 'detalhe privado');
    });
    await expectLater(service.buscarLocais('academia', origem),
        throwsA(isA<MapaServiceException>().having(
          (e) => e.mensagem, 'mensagem', 'Você não tem permissão para esta consulta.',
        )));
  });

  test('rejeita resposta callable que não é mapa', () async {
    final service = MapaService(chamar: (_, _) async => []);
    await expectLater(service.buscarLocais('academia', origem),
        throwsA(isA<MapaServiceException>()));
  });

  test('valida tipos e coordenadas de locais', () {
    for (final lat in [91, double.nan, '5']) {
      expect(() => LocalAcademia.fromMap({...local, 'lat': lat}), throwsFormatException);
    }
    expect(() => ResultadoBusca.fromMap({'locais': [local]}), throwsFormatException);
    expect(() => ResultadoBusca.fromMap({'locais': List.filled(11, local),
      'simulado': true}), throwsFormatException);
  });

  test('rejeita polilinhas incompletas e distâncias inválidas', () {
    for (final valor in ['', '_', '?', '??', '!!', '~~~~~~~']) {
      expect(() => Rota.decodificarPolyline(valor), throwsFormatException);
    }
    for (final distancia in [-1, 1.5, double.infinity]) {
      expect(() => Rota.fromMap({'distancia': distancia, 'duracao': 1,
        'polyline': polyline, 'simulado': false}), throwsFormatException);
    }
  });

  test('mock produz resultados marcados e modalidades distintas', () async {
    const service = MapaServiceMock();
    expect((await service.buscarLocais('academia', origem)).simulado, isTrue);
    final carro = await service.calcularRota(origem, destino, ModoTransporte.carro);
    final pe = await service.calcularRota(origem, destino, ModoTransporte.aPe);
    expect(carro.simulado && pe.simulado, isTrue);
    expect(pe.duracaoSegundos, greaterThan(carro.duracaoSegundos));
    await expectLater(service.calcularRota(origem, origem, ModoTransporte.carro),
        throwsA(isA<MapaServiceException>()));
  });
}
