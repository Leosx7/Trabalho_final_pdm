import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/maps_config.dart';
import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'mapa_service.dart';

enum PlataformaMapaMobile { android, ios }

/// Serviço REST para Android/iOS. O chamador é responsável por fechar o client.
/// Não deve ser utilizado no navegador; a Web terá implementação própria.
class MapaServiceMobile implements ServicoMapa {
  static final _placesUri =
      Uri.https('places.googleapis.com', '/v1/places:searchText');

  final MapsConfig config;
  final PlataformaMapaMobile plataforma;
  final http.Client client;
  final Duration timeout;

  MapaServiceMobile({
    required this.config,
    required this.plataforma,
    required this.client,
    this.timeout = const Duration(seconds: 12),
  });

  Map<String, String> _cabecalhos(String campos) {
    if (!config.permitirConsultasReais) {
      throw const MapaServiceException('Consultas reais desativadas.');
    }
    final android = plataforma == PlataformaMapaMobile.android;
    if (!(android ? config.androidConfigurado : config.iosConfigurado)) {
      throw const MapaServiceException('Serviço de mapas não configurado.');
    }
    return {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key':
          (android ? config.androidServicesKey : config.iosServicesKey).trim(),
      'X-Goog-FieldMask': campos,
      if (android) ...{
        'X-Android-Package': MapsConfig.androidPackage,
        'X-Android-Cert': config.androidCertSha1Normalizado,
      } else
        'X-Ios-Bundle-Identifier': MapsConfig.iosBundle,
    };
  }

  /// Mantém endpoints fixos e não segue redirecionamentos com credenciais.
  Future<Map<String, dynamic>> _consultar(
    Uri uri,
    String campos,
    Map<String, dynamic> dados,
  ) async {
    final cabecalhos = _cabecalhos(campos);
    try {
      final request = http.Request('POST', uri)
        ..followRedirects = false
        ..headers.addAll(cabecalhos)
        ..body = jsonEncode(dados);
      final resposta = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout);
      if (resposta.statusCode != 200) {
        throw _erroHttp(resposta.statusCode);
      }
      final json = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (json is! Map<String, dynamic> || json.containsKey('error')) {
        throw const FormatException('Resposta inválida.');
      }
      return json;
    } on TimeoutException {
      throw const MapaServiceException('Tempo de consulta excedido.');
    } on MapaServiceException {
      rethrow;
    } on FormatException {
      throw const MapaServiceException('Resposta de mapas inválida.');
    } catch (_) {
      // Nunca propagar detalhes HTTP, cabeçalhos, chaves ou dados da busca.
      throw const MapaServiceException('Não foi possível conectar ao serviço de mapas.');
    }
  }

  static MapaServiceException _erroHttp(int status) {
    if (status == 401 || status == 403) {
      return const MapaServiceException('Acesso ao serviço de mapas negado.');
    }
    if (status == 429) {
      return const MapaServiceException('Limite de consultas atingido.');
    }
    if (status == 400) {
      return const MapaServiceException('Consulta de mapas inválida.');
    }
    return const MapaServiceException('Não foi possível concluir a consulta de mapas.');
  }

  @override
  Future<ResultadoBusca> buscarLocais(
    String texto,
    CoordenadaMapa centro,
  ) async {
    final consulta = validarTextoBusca(texto);
    final dados = await _consultar(
      _placesUri,
      'places.id,places.displayName,places.formattedAddress,places.location',
      {
        'textQuery': consulta,
        'languageCode': 'pt-BR',
        'regionCode': 'BR',
        'pageSize': 10,
        'locationBias': {
          'circle': {
            'center': {
              'latitude': centro.latitude,
              'longitude': centro.longitude,
            },
            'radius': 20000.0,
          },
        },
      },
    );
    try {
      final lista = dados['places'];
      if (lista == null && !dados.containsKey('places')) {
        return ResultadoBusca(locais: const [], simulado: false);
      }
      if (lista is! List) {
        throw const FormatException('Lista de locais inválida.');
      }
      return ResultadoBusca(
        locais: lista.take(10).map(_converterLocal),
        simulado: false,
      );
    } on FormatException {
      throw const MapaServiceException('Resposta de mapas inválida.');
    }
  }

  static LocalAcademia _converterLocal(dynamic valor) {
    if (valor is! Map<String, dynamic>) {
      throw const FormatException('Local inválido.');
    }
    final id = valor['id'];
    final nome = valor['displayName'];
    final endereco = valor['formattedAddress'];
    final posicao = valor['location'];
    if (id is! String ||
        nome is! Map<String, dynamic> ||
        nome['text'] is! String ||
        (endereco != null && endereco is! String) ||
        posicao is! Map<String, dynamic>) {
      throw const FormatException('Local inválido.');
    }
    // LatLng omite valores escalares iguais a zero na representação JSON.
    final lat = posicao['latitude'] ?? 0;
    final lng = posicao['longitude'] ?? 0;
    if (lat is! num || lng is! num) {
      throw const FormatException('Coordenadas inválidas.');
    }
    return LocalAcademia(
      id: id,
      nome: nome['text'] as String,
      endereco: endereco as String? ?? '',
      posicao: CoordenadaMapa(lat.toDouble(), lng.toDouble()),
    );
  }

  @override
  Future<Rota> calcularRota(
    CoordenadaMapa origem,
    CoordenadaMapa destino,
    ModoTransporte modo,
  ) async {
    validarPontosRota(origem, destino);
    throw const MapaServiceException('Consulta de rotas ainda não implementada.');
  }
}
