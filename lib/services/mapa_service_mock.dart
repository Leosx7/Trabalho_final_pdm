import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'mapa_service.dart';

/// Não acessa Firebase, Google Maps, rede ou dados reais de localização.
class MapaServiceMock implements ServicoMapa {
  const MapaServiceMock();

  @override
  Future<ResultadoBusca> buscarLocais(String texto, LatLng centro) async {
    final consulta = texto.trim();
    if (consulta.length < 3 || consulta.length > 150) {
      throw const MapaServiceException('Digite entre 3 e 150 caracteres.');
    }
    return ResultadoBusca(
      simulado: true,
      locais: [
        LocalAcademia(
          id: 'demo-1',
          nome: 'Academia Exemplo (simulada)',
          endereco: 'Endereço fictício',
          posicao: LatLng(
            (centro.latitude + 0.005).clamp(-90.0, 90.0).toDouble(),
            centro.longitude + 0.005,
          ),
        ),
      ],
    );
  }

  @override
  Future<Rota> calcularRota(
    LatLng origem, LatLng destino, ModoTransporte modo,
  ) async {
    if (origem == destino) {
      throw const MapaServiceException('Origem e destino devem ser diferentes.');
    }
    return Rota(
      pontos: [origem, destino],
      distanciaMetros: 1200,
      duracaoSegundos: modo == ModoTransporte.aPe ? 900 : 240,
      simulado: true,
    );
  }
}
