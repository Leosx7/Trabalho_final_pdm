import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:treino_em_dia/config/maps_config.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_mobile.dart';

const _config = MapsConfig(
  mapsConfigurado: true,
  androidServicesKey: 'android-ficticia',
  androidCertSha1: '0123456789abcdef0123456789abcdef01234567',
  iosServicesKey: 'ios-ficticia',
);
const _polyline = '_p~iF~ps|U_ulLnnqC';
final _origem = CoordenadaMapa(38.5, -120.2);
final _destino = CoordenadaMapa(40.7, -120.95);

Map<String, dynamic> _rota() => {
  'distanceMeters': 1200,
  'duration': '165.25s',
  'polyline': {'encodedPolyline': _polyline},
};

http.Response _json(Object valor) =>
    http.Response(jsonEncode(valor), 200);

Matcher _mensagem(String mensagem) => throwsA(
  isA<MapaServiceException>().having((e) => e.mensagem, 'mensagem', mensagem),
);

MapaServiceMobile _servico(
  MockClient client, {
  MapsConfig config = _config,
  PlataformaMapaMobile plataforma = PlataformaMapaMobile.android,
  Duration timeout = const Duration(seconds: 12),
}) {
  addTearDown(client.close);
  return MapaServiceMobile(
    config: config,
    plataforma: plataforma,
    client: client,
    timeout: timeout,
  );
}

void main() {
  test('decodifica polilinha com deltas positivos e negativos', () {
    final pontos = Rota.decodificarPolyline(_polyline);
    expect(pontos, [_origem, _destino]);
    expect(() => pontos.clear(), throwsUnsupportedError);
    expect(Rota.decodificarPolyline('????'), [
      CoordenadaMapa(0, 0), CoordenadaMapa(0, 0),
    ]);
  });

  test('rejeita polilinhas vazias, truncadas ou fora dos limites', () {
    for (final valor in [
      '', '?', '??', '?????', '!!!!', '~~~~~~?', List.filled(200001, '~').join(),
      '_p~iF~ps|U_ulLnnq', '~~~~~B???',
    ]) {
      expect(() => Rota.decodificarPolyline(valor), throwsFormatException,
          reason: 'Polilinha inválida deve ser rejeitada.');
    }
  });

  test('converte duração protobuf e rejeita formatos inválidos', () {
    expect(Rota.decodificarDuracao('165s'), 165);
    expect(Rota.decodificarDuracao('165.000000001s'), 166);
    expect(Rota.decodificarDuracao('0s'), 0);
    expect(Rota.decodificarDuracao('165.000s'), 165);
    for (final valor in [
      '', '-1s', 'NaNs', '1e3s', '1.1234567890s', '1.0',
      '315576000001s', '315576000000.1s', '1s\n',
    ]) {
      expect(() => Rota.decodificarDuracao(valor), throwsFormatException);
    }
  });

  test('carro: POST com waypoints, chave e máscara de campos', () async {
    final service = _servico(MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(),
          'https://routes.googleapis.com/directions/v2:computeRoutes');
      expect(request.followRedirects, isFalse);
      expect(request.headers['X-Goog-Api-Key'], 'android-ficticia');
      expect(request.headers['X-Android-Package'], MapsConfig.androidPackage);
      expect(request.headers['X-Goog-FieldMask'],
          'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline');
      final dados = jsonDecode(request.body) as Map<String, dynamic>;
      expect(dados['origin'], {
        'location': {'latLng': {'latitude': 38.5, 'longitude': -120.2}},
      });
      expect(dados['destination'], {
        'location': {'latLng': {'latitude': 40.7, 'longitude': -120.95}},
      });
      expect(dados['travelMode'], 'DRIVE');
      expect(dados['routingPreference'], 'TRAFFIC_UNAWARE');
      expect(dados['computeAlternativeRoutes'], isFalse);
      expect(dados['polylineEncoding'], 'ENCODED_POLYLINE');
      expect(dados['polylineQuality'], 'OVERVIEW');
      return _json({'routes': [_rota()]});
    }));
    final rota = await service.calcularRota(_origem, _destino, ModoTransporte.carro);
    expect(rota.distanciaMetros, 1200);
    expect(rota.duracaoSegundos, 166);
    expect(rota.pontos, [_origem, _destino]);
    expect(rota.simulado, isFalse);
  });

  test('caminhada no iOS: WALK sem preferência de trânsito', () async {
    final service = _servico(
      MockClient((request) async {
        expect(request.headers['X-Goog-Api-Key'], 'ios-ficticia');
        expect(request.headers['X-Ios-Bundle-Identifier'], MapsConfig.iosBundle);
        final dados = jsonDecode(request.body) as Map<String, dynamic>;
        expect(dados['travelMode'], 'WALK');
        expect(dados.containsKey('routingPreference'), isFalse);
        return _json({'routes': [_rota()..remove('distanceMeters')]});
      }),
      plataforma: PlataformaMapaMobile.ios,
    );
    final rota = await service.calcularRota(_origem, _destino, ModoTransporte.aPe);
    expect(rota.distanciaMetros, 0);
  });

  test('origem igual ao destino e modo demo bloqueiam requisições', () async {
    var chamadas = 0;
    final client = MockClient((_) async {
      chamadas++;
      return _json({});
    });
    final service = _servico(client);
    await expectLater(
      service.calcularRota(_origem, _origem, ModoTransporte.carro),
      _mensagem('Origem e destino devem ser diferentes.'),
    );
    final demo = _servico(
      MockClient((_) async {
        chamadas++;
        return _json({});
      }),
      config: const MapsConfig(demonstracao: true, mapsConfigurado: true),
    );
    await expectLater(
      demo.calcularRota(_origem, _destino, ModoTransporte.carro),
      _mensagem('Consultas reais desativadas.'),
    );
    expect(chamadas, 0);
  });

  test('ausência de rotas possui mensagem específica', () async {
    for (final valor in [{}, {'routes': []}]) {
      final service = _servico(MockClient((_) async => _json(valor)));
      await expectLater(
        service.calcularRota(_origem, _destino, ModoTransporte.aPe),
        _mensagem('Nenhuma rota encontrada.'),
      );
    }
  });

  test('respostas de rotas inválidas são rejeitadas', () async {
    for (final valor in [
      {'routes': null},
      {'routes': [null]},
      {'routes': [_rota()..['distanceMeters'] = -1]},
      {'routes': [_rota()..['distanceMeters'] = 1.5]},
      {'routes': [_rota()..remove('duration')]},
      {'routes': [_rota()..['duration'] = 'invalida']},
      {'routes': [_rota()..['polyline'] = {}]},
      {'routes': [_rota()..['polyline'] = {'encodedPolyline': '?'}]},
    ]) {
      final service = _servico(MockClient((_) async => _json(valor)));
      await expectLater(
        service.calcularRota(_origem, _destino, ModoTransporte.carro),
        _mensagem('Resposta de mapas inválida.'),
      );
    }
  });

  test('erro HTTP e timeout reutilizam tratamento seguro', () async {
    final negado = _servico(
      MockClient((_) async => http.Response('segredo-ficticio', 403)),
    );
    await expectLater(
      negado.calcularRota(_origem, _destino, ModoTransporte.carro),
      _mensagem('Acesso ao serviço de mapas negado.'),
    );
    final pendente = Completer<http.Response>();
    final lento = _servico(
      MockClient((_) => pendente.future),
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(
      lento.calcularRota(_origem, _destino, ModoTransporte.carro),
      _mensagem('Tempo de consulta excedido.'),
    );
    pendente.complete(_json({}));
  });
}
