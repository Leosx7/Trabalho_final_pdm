import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/config/maps_config.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_factory.dart';
import 'package:treino_em_dia/services/mapa_service_mock.dart';
import 'package:treino_em_dia/services/mapa_service_web.dart';

typedef Dados = Map<String, Object?>;
typedef Consulta = Future<List<Dados>> Function(Dados);

class GatewayFake implements MapsWebGateway {
  final Consulta? busca;
  final Consulta? rota;
  int chamadas = 0;

  GatewayFake({this.busca, this.rota});

  @override
  Future<List<Dados>> buscar(Dados dados) {
    chamadas++;
    return busca!(dados);
  }

  @override
  Future<List<Dados>> rotas(Dados dados) {
    chamadas++;
    return rota!(dados);
  }
}

final _origem = CoordenadaMapa(-5.09, -42.8);
final _destino = CoordenadaMapa(-5.1, -42.81);

MapaServiceWeb _service(GatewayFake gateway, {
  MapsConfig config = const MapsConfig(mapsConfigurado: true),
  Duration timeout = const Duration(seconds: 30),
}) => MapaServiceWeb(config: config, gateway: gateway, timeout: timeout);

Matcher _mensagem(String mensagem) => throwsA(
  isA<MapaServiceException>().having((e) => e.mensagem, 'mensagem', mensagem),
);

Dados _local(int i) => {
  'id': 'local-$i',
  'displayName': 'Academia $i',
  'formattedAddress': 'Rua Exemplo',
  'location': {'lat': -5.1, 'lng': -42.81},
};

Dados _rota() => {
  'distanceMeters': 1000,
  'durationMillis': 125250,
  'path': [
    {'lat': -5.09, 'lng': -42.8},
    {'lat': -5.1, 'lng': -42.81},
  ],
};

void main() {
  test('Places: parâmetros e conversão dos resultados', () async {
    final gateway = GatewayFake(busca: (dados) async {
      expect(dados['textQuery'], 'academia');
      expect(dados['fields'], ['id', 'displayName', 'formattedAddress', 'location']);
      expect(dados['locationBias'], {
        'center': {'lat': -5.09, 'lng': -42.8},
        'radius': 20000,
      });
      expect(dados['maxResultCount'], 10);
      return List.generate(12, _local);
    });
    final resultado = await _service(gateway).buscarLocais(' academia ', _origem);
    expect(resultado.simulado, isFalse);
    expect(resultado.locais.length, 10);
    expect(resultado.locais.first.posicao, _destino);
    expect(resultado.locais.first.nome, 'Academia 0');
  });

  test('Routes: usa DRIVING e WALKING e converte milissegundos', () async {
    for (final modo in ModoTransporte.values) {
      final gateway = GatewayFake(rota: (dados) async {
        final carro = modo == ModoTransporte.carro;
        expect(dados['travelMode'], carro ? 'DRIVING' : 'WALKING');
        expect(dados.containsKey('routingPreference'), carro);
        expect(dados['origin'], {'lat': -5.09, 'lng': -42.8});
        expect(dados['destination'], {'lat': -5.1, 'lng': -42.81});
        expect(dados['fields'], ['distanceMeters', 'durationMillis', 'path']);
        return [_rota()];
      });
      final rota = await _service(gateway).calcularRota(_origem, _destino, modo);
      expect(rota.pontos, [_origem, _destino]);
      expect(rota.distanciaMetros, 1000);
      expect(rota.duracaoSegundos, 126);
      expect(rota.simulado, isFalse);
    }
  });

  test('modo demo e configuração ausente não acessam gateway', () async {
    final gateway = GatewayFake();
    for (final config in [
      const MapsConfig(),
      const MapsConfig(demonstracao: true, mapsConfigurado: true),
    ]) {
      final service = _service(gateway, config: config);
      await expectLater(service.buscarLocais('academia', _origem),
          _mensagem('Consultas reais desativadas.'));
      await expectLater(
        service.calcularRota(_origem, _destino, ModoTransporte.carro),
        _mensagem('Consultas reais desativadas.'),
      );
    }
    expect(gateway.chamadas, 0);
  });

  test('valida parâmetros antes de acessar SDK', () async {
    final gateway = GatewayFake();
    final service = _service(gateway);
    await expectLater(service.buscarLocais(' a ', _origem),
        _mensagem('Digite entre 3 e 150 caracteres.'));
    await expectLater(
      service.calcularRota(_origem, _origem, ModoTransporte.aPe),
      _mensagem('Origem e destino devem ser diferentes.'),
    );
    expect(gateway.chamadas, 0);
  });

  test('sem resultados e sem rota', () async {
    final service = _service(GatewayFake(
      busca: (_) async => [], rota: (_) async => [],
    ));
    expect((await service.buscarLocais('academia', _origem)).locais, isEmpty);
    await expectLater(
      service.calcularRota(_origem, _destino, ModoTransporte.aPe),
      _mensagem('Nenhuma rota encontrada.'),
    );
  });

  test('respostas inválidas não são exibidas como resultados reais', () async {
    final service = _service(GatewayFake(
      busca: (_) async => [_local(1)..['location'] = {'lat': 91, 'lng': 0}],
      rota: (_) async => [_rota()..['durationMillis'] = double.infinity],
    ));
    await expectLater(service.buscarLocais('academia', _origem),
        _mensagem('Resposta de mapas inválida.'));
    await expectLater(
      service.calcularRota(_origem, _destino, ModoTransporte.carro),
      _mensagem('Resposta de mapas inválida.'),
    );
  });

  test('falhas externas e timeout são sanitizados', () async {
    final erro = _service(GatewayFake(
      busca: (_) async => throw StateError('segredo-ficticio'),
    ));
    await expectLater(erro.buscarLocais('academia', _origem),
        _mensagem('Não foi possível concluir a consulta de mapas.'));
    final pendente = Completer<List<Dados>>();
    final lento = _service(
      GatewayFake(busca: (_) => pendente.future),
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(lento.buscarLocais('academia', _origem),
        _mensagem('Tempo de consulta excedido.'));
    pendente.complete([]);
  });

  test('factory prioriza demonstração e não habilita mock implicitamente', () async {
    final demo = criarServicoMapa(config: const MapsConfig(
      demonstracao: true, mapsConfigurado: true,
    ));
    addTearDown(demo.dispose);
    expect(demo.service, isA<MapaServiceMock>());
    final desligado = criarServicoMapa(config: const MapsConfig());
    addTearDown(desligado.dispose);
    await expectLater(desligado.service.buscarLocais('academia', _origem),
        _mensagem('Serviço de mapas não configurado.'));
  });
}
