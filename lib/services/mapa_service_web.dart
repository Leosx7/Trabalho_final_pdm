import 'dart:async';

import '../config/maps_config.dart';
import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'mapa_service.dart';

/// Fronteira com o SDK JavaScript. Permite testar a lógica sem navegador,
/// sem carregar o Google Maps e sem consumir as APIs.
abstract interface class MapsWebGateway {
  Future<List<Map<String, Object?>>> buscar(Map<String, Object?> dados);
  Future<List<Map<String, Object?>>> rotas(Map<String, Object?> dados);
}

/// Serviço Web em Dart; a implementação do gateway usa dart:js_interop.
class MapaServiceWeb implements ServicoMapa {
  final MapsConfig config;
  final MapsWebGateway gateway;
  final Duration timeout;

  const MapaServiceWeb({
    required this.config,
    required this.gateway,
    this.timeout = const Duration(seconds: 30),
  });

  void _verificarConfiguracao() {
    if (!config.permitirConsultasReais) {
      throw const MapaServiceException('Consultas reais desativadas.');
    }
  }

  static Map<String, Object?> _ponto(CoordenadaMapa ponto) => {
    'lat': ponto.latitude,
    'lng': ponto.longitude,
  };

  static CoordenadaMapa _coordenada(Object? valor) {
    if (valor is! Map) throw const FormatException('Coordenada inválida.');
    final lat = valor['lat'];
    final lng = valor['lng'];
    if (lat is! num || lng is! num) {
      throw const FormatException('Coordenada inválida.');
    }
    return CoordenadaMapa(lat.toDouble(), lng.toDouble());
  }

  Future<T> _executar<T>(Future<T> Function() operacao) async {
    _verificarConfiguracao();
    try {
      return await operacao().timeout(timeout);
    } on TimeoutException {
      throw const MapaServiceException('Tempo de consulta excedido.');
    } on MapaServiceException {
      rethrow;
    } on FormatException {
      throw const MapaServiceException('Resposta de mapas inválida.');
    } catch (_) {
      // Não propagar mensagens do SDK, chaves nem dados da consulta.
      throw const MapaServiceException(
        'Não foi possível concluir a consulta de mapas.',
      );
    }
  }

  @override
  Future<ResultadoBusca> buscarLocais(
    String texto,
    CoordenadaMapa centro,
  ) async {
    final consulta = validarTextoBusca(texto);
    return _executar(() async {
      final locais = await gateway.buscar({
        'textQuery': consulta,
        'fields': ['id', 'displayName', 'formattedAddress', 'location'],
        'language': 'pt-BR',
        'region': 'BR',
        'maxResultCount': 10,
        'locationBias': {'center': _ponto(centro), 'radius': 20000},
      });
      return ResultadoBusca(
        locais: locais.take(10).map((local) {
          final id = local['id'];
          final nome = local['displayName'];
          final endereco = local['formattedAddress'];
          if (id is! String || nome is! String ||
              (endereco != null && endereco is! String)) {
            throw const FormatException('Local inválido.');
          }
          return LocalAcademia(
            id: id,
            nome: nome,
            endereco: endereco as String? ?? '',
            posicao: _coordenada(local['location']),
          );
        }),
        simulado: false,
      );
    });
  }

  @override
  Future<Rota> calcularRota(
    CoordenadaMapa origem,
    CoordenadaMapa destino,
    ModoTransporte modo,
  ) async {
    validarPontosRota(origem, destino);
    return _executar(() async {
      final rotas = await gateway.rotas({
        'origin': _ponto(origem),
        'destination': _ponto(destino),
        'travelMode': modo == ModoTransporte.carro ? 'DRIVING' : 'WALKING',
        if (modo == ModoTransporte.carro)
          'routingPreference': 'TRAFFIC_UNAWARE',
        'computeAlternativeRoutes': false,
        'polylineQuality': 'OVERVIEW',
        'language': 'pt-BR',
        'region': 'BR',
        'fields': ['distanceMeters', 'durationMillis', 'path'],
      });
      if (rotas.isEmpty) {
        throw const MapaServiceException('Nenhuma rota encontrada.');
      }
      final rota = rotas.first;
      final distancia = rota['distanceMeters'];
      final duracao = rota['durationMillis'];
      final pontos = rota['path'];
      if (distancia is! num ||
          !distancia.isFinite ||
          distancia < 0 ||
          distancia > 2147483647 ||
          distancia != distancia.truncate() ||
          duracao is! num ||
          !duracao.isFinite ||
          duracao < 0 ||
          duracao > 315576000000000 ||
          pontos is! List ||
          pontos.length < 2 ||
          pontos.length > 100000) {
        throw const FormatException('Rota inválida.');
      }
      return Rota(
        pontos: pontos.map(_coordenada),
        distanciaMetros: distancia.toInt(),
        duracaoSegundos: (duracao / 1000).ceil(),
        simulado: false,
      );
    });
  }
}
