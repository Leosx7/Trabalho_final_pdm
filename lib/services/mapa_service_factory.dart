import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/maps_config.dart';
import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'mapa_service.dart';
import 'limite_mapas.dart';
import 'mapa_service_limitado.dart';
import 'mapa_service_mobile.dart';
import 'mapa_service_mock.dart';
import 'mapa_service_web.dart';
import 'maps_web_gateway.dart';

/// Mantém o ciclo de vida do cliente HTTP sob responsabilidade do chamador.
class SessaoServicoMapa {
  final ServicoMapa service;
  final VoidCallback _fechar;

  SessaoServicoMapa(this.service, {VoidCallback? fechar})
      : _fechar = fechar ?? _semRecursos;

  static void _semRecursos() {}
  void dispose() => _fechar();
}

SessaoServicoMapa criarServicoMapa({
  MapsConfig config = const MapsConfig.fromEnvironment(),
  String uid = '',
}) {
  if (config.demonstracao) {
    return SessaoServicoMapa(const MapaServiceMock());
  }
  if (!config.permitirConsultasReais) {
    return SessaoServicoMapa(const _Indisponivel(
      'Serviço de mapas não configurado.',
    ));
  }
  if (uid.trim().isEmpty) {
    return SessaoServicoMapa(const _Indisponivel('Entre na conta para consultar mapas.'));
  }
  SessaoServicoMapa limitar(ServicoMapa interno, {VoidCallback? fechar}) {
    final limitado = MapaServiceLimitado(
      interno: interno,
      limite: LimiteMapas(uid: uid, armazenamento: PreferenciasLimiteMapa()),
    );
    return SessaoServicoMapa(limitado, fechar: () {
      limitado.dispose();
      fechar?.call();
    });
  }
  if (kIsWeb) {
    return limitar(MapaServiceWeb(
      config: config,
      gateway: criarMapsWebGateway(),
    ));
  }
  final plataforma = switch (defaultTargetPlatform) {
    TargetPlatform.android => PlataformaMapaMobile.android,
    TargetPlatform.iOS => PlataformaMapaMobile.ios,
    _ => null,
  };
  if (plataforma == null) {
    return SessaoServicoMapa(const _Indisponivel(
      'Mapas indisponíveis nesta plataforma.',
    ));
  }
  if (!(plataforma == PlataformaMapaMobile.android
      ? config.androidConfigurado : config.iosConfigurado)) {
    return SessaoServicoMapa(const _Indisponivel(
      'Serviço de mapas não configurado.',
    ));
  }
  final client = http.Client();
  return limitar(
    MapaServiceMobile(config: config, plataforma: plataforma, client: client),
    fechar: client.close,
  );
}

class _Indisponivel implements ServicoMapa {
  final String mensagem;
  const _Indisponivel(this.mensagem);

  @override
  Future<ResultadoBusca> buscarLocais(
    String texto, CoordenadaMapa centro,
  ) async => throw MapaServiceException(mensagem);

  @override
  Future<Rota> calcularRota(
    CoordenadaMapa origem, CoordenadaMapa destino, ModoTransporte modo,
  ) async => throw MapaServiceException(mensagem);
}
