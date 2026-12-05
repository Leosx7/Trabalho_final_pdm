import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:treino_em_dia/config/maps_config.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_mobile.dart';

const _config = MapsConfig(
  mapsConfigurado: true,
  androidServicesKey: 'android-ficticia',
  androidCertSha1: '0123456789abcdef0123456789abcdef01234567',
  iosServicesKey: 'ios-ficticia',
);

final _centro = CoordenadaMapa(-5.0892, -42.8019);

Map<String, dynamic> _local(int i) => {
  'id': 'local-$i',
  'displayName': {'text': 'Academia São João $i'},
  'formattedAddress': 'Rua Exemplo',
  'location': {'latitude': -5.1, 'longitude': -42.8},
};

http.Response _json(Object valor) => http.Response.bytes(
  utf8.encode(jsonEncode(valor)),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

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
  test('Android: POST com campos mínimos e preferência geográfica', () async {
    final service = _servico(MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(),
          'https://places.googleapis.com/v1/places:searchText');
      expect(request.followRedirects, isFalse);
      expect(request.headers['X-Goog-Api-Key'], 'android-ficticia');
      expect(request.headers['X-Android-Package'], MapsConfig.androidPackage);
      expect(request.headers['X-Android-Cert'],
          '0123456789ABCDEF0123456789ABCDEF01234567');
      expect(request.headers.containsKey('X-Ios-Bundle-Identifier'), isFalse);
      expect(request.headers['X-Goog-FieldMask'],
          'places.id,places.displayName,places.formattedAddress,places.location');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['textQuery'], 'academias');
      expect(body['languageCode'], 'pt-BR');
      expect(body['regionCode'], 'BR');
      expect(body['pageSize'], 10);
      expect(body['locationBias'], {
        'circle': {
          'center': {'latitude': -5.0892, 'longitude': -42.8019},
          'radius': 20000.0,
        },
      });
      return _json({'places': [_local(1)]});
    }));
    final resultado = await service.buscarLocais(' academias ', _centro);
    expect(resultado.simulado, isFalse);
    expect(resultado.locais.single.nome, 'Academia São João 1');
    expect(resultado.locais.single.posicao, CoordenadaMapa(-5.1, -42.8));
  });

  test('iOS: usa chave e bundle ID próprios, sem cabeçalhos Android', () async {
    final service = _servico(
      MockClient((request) async {
        expect(request.headers['X-Goog-Api-Key'], 'ios-ficticia');
        expect(request.headers['X-Ios-Bundle-Identifier'], MapsConfig.iosBundle);
        expect(request.headers.containsKey('X-Android-Cert'), isFalse);
        expect(request.headers.containsKey('X-Android-Package'), isFalse);
        return _json({});
      }),
      plataforma: PlataformaMapaMobile.ios,
    );
    final resultado = await service.buscarLocais('Rua Exemplo', _centro);
    expect(resultado.locais, isEmpty);
    expect(resultado.simulado, isFalse);
  });

  test('limita resultados a dez e aceita coordenadas zero omitidas', () async {
    final locais = List.generate(12, _local);
    locais[0]['location'] = <String, dynamic>{};
    final service = _servico(MockClient((_) async => _json({'places': locais})));
    final resultado = await service.buscarLocais('academia', _centro);
    expect(resultado.locais.length, 10);
    expect(resultado.locais.first.posicao, CoordenadaMapa(0, 0));
  });

  test('modo demo, chave ausente e texto inválido bloqueiam a rede', () async {
    final demo = _servico(
      MockClient((_) async => throw StateError('Rede inesperada')),
      config: const MapsConfig(demonstracao: true, mapsConfigurado: true),
    );
    await expectLater(demo.buscarLocais('academia', _centro),
        _mensagem('Consultas reais desativadas.'));
    final semChave = _servico(
      MockClient((_) async => throw StateError('Rede inesperada')),
      config: const MapsConfig(mapsConfigurado: true),
    );
    await expectLater(semChave.buscarLocais('academia', _centro),
        _mensagem('Serviço de mapas não configurado.'));
    final service = _servico(MockClient((_) async => throw StateError('Rede inesperada')));
    await expectLater(service.buscarLocais(' a ', _centro),
        _mensagem('Digite entre 3 e 150 caracteres.'));
  });

  test('respostas inválidas são rejeitadas sem expor conteúdo externo', () async {
    for (final valor in [
      [],
      {'places': 'invalido'},
      {'places': [null]},
      {'places': [_local(1)..['location'] = {'latitude': 91}]},
      {'error': 'segredo-ficticio'},
    ]) {
      final service = _servico(MockClient((_) async => _json(valor)));
      await expectLater(service.buscarLocais('academia', _centro),
          _mensagem('Resposta de mapas inválida.'));
    }
    final service = _servico(MockClient((_) async => http.Response('{', 200)));
    await expectLater(service.buscarLocais('academia', _centro),
        _mensagem('Resposta de mapas inválida.'));
  });

  test('erros HTTP são sanitizados', () async {
    for (final entry in {
      400: 'Consulta de mapas inválida.',
      401: 'Acesso ao serviço de mapas negado.',
      403: 'Acesso ao serviço de mapas negado.',
      429: 'Limite de consultas atingido.',
      302: 'Não foi possível concluir a consulta de mapas.',
      500: 'Não foi possível concluir a consulta de mapas.',
    }.entries) {
      final service = _servico(
        MockClient((_) async => http.Response('segredo-ficticio', entry.key)),
      );
      await expectLater(service.buscarLocais('academia', _centro),
          _mensagem(entry.value));
    }
  });

  test('falha de transporte não expõe detalhes', () async {
    final service = _servico(MockClient((_) async {
      throw http.ClientException('segredo-ficticio');
    }));
    await expectLater(service.buscarLocais('academia', _centro),
        _mensagem('Não foi possível conectar ao serviço de mapas.'));
  });

  test('timeout é tratado sem expor dados', () async {
    final pendente = Completer<http.Response>();
    final service = _servico(
      MockClient((_) => pendente.future),
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(service.buscarLocais('academia', _centro),
        _mensagem('Tempo de consulta excedido.'));
    pendente.complete(_json({}));
  });
}
