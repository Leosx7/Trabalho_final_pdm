import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';

/// Contrato comum aos serviços REST, Web e de demonstração.
abstract interface class ServicoMapa {
  Future<ResultadoBusca> buscarLocais(String texto, CoordenadaMapa centro);
  Future<Rota> calcularRota(
    CoordenadaMapa origem,
    CoordenadaMapa destino,
    ModoTransporte modo,
  );
}

class MapaServiceException implements Exception {
  final String mensagem;
  const MapaServiceException(this.mensagem);
}

String validarTextoBusca(String texto) {
  final consulta = texto.trim();
  if (consulta.length < 3 || consulta.length > 150) {
    throw const MapaServiceException('Digite entre 3 e 150 caracteres.');
  }
  return consulta;
}

void validarPontosRota(CoordenadaMapa origem, CoordenadaMapa destino) {
  if (origem == destino) {
    throw const MapaServiceException('Origem e destino devem ser diferentes.');
  }
}
