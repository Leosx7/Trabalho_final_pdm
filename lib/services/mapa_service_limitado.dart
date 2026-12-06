import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'limite_mapas.dart';
import 'mapa_service.dart';

/// Bloqueia concorrência por conta e tipo no mesmo isolate, mesmo ao
/// trocar de aba. Não armazena coordenadas, consultas ou resultados.
class MapaServiceLimitado implements ServicoMapa {
  final ServicoMapa interno;
  final LimiteMapas limite;
  static final Set<String> _pendentes = {};
  bool _fechado = false;

  MapaServiceLimitado({required this.interno, required this.limite});

  void dispose() => _fechado = true;

  Future<T> _executar<T>(TipoConsultaMapa tipo, Future<T> Function() operacao) async {
    if (_fechado) {
      throw const MapaServiceException('Sessão de mapas encerrada.');
    }
    final chave = '${Uri.encodeComponent(limite.uid)}:${tipo.name}';
    if (!_pendentes.add(chave)) {
      throw const MapaServiceException('Já existe uma consulta deste tipo em andamento.');
    }
    try {
      await limite.reservar(tipo);
      if (_fechado) {
        throw const MapaServiceException('Sessão de mapas encerrada.');
      }
      return await operacao();
    } finally {
      _pendentes.remove(chave);
    }
  }

  @override
  Future<ResultadoBusca> buscarLocais(String texto, CoordenadaMapa centro) async {
    final consulta = validarTextoBusca(texto);
    return _executar(TipoConsultaMapa.busca, () => interno.buscarLocais(consulta, centro));
  }

  @override
  Future<Rota> calcularRota(CoordenadaMapa origem, CoordenadaMapa destino, ModoTransporte modo) async {
    validarPontosRota(origem, destino);
    return _executar(TipoConsultaMapa.rota, () => interno.calcularRota(origem, destino, modo));
  }
}
