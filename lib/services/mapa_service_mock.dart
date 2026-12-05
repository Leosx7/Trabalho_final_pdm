import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import 'mapa_service.dart';

/// Demonstração sem acesso ao Firebase, APIs externas ou localização real.
class MapaServiceMock implements ServicoMapa {
  const MapaServiceMock();

  @override
  Future<ResultadoBusca> buscarLocais(
    String texto,
    CoordenadaMapa centro,
  ) async {
    validarTextoBusca(texto);
    return ResultadoBusca(
      simulado: true,
      locais: [
        LocalAcademia(
          id: 'demo-1',
          nome: 'Academia Exemplo (simulada)',
          endereco: 'Endereço fictício',
          posicao: CoordenadaMapa(
            (centro.latitude + 0.005).clamp(-90.0, 90.0).toDouble(),
            (centro.longitude + 0.005).clamp(-180.0, 180.0).toDouble(),
          ),
        ),
      ],
    );
  }

  @override
  Future<Rota> calcularRota(
    CoordenadaMapa origem,
    CoordenadaMapa destino,
    ModoTransporte modo,
  ) async {
    validarPontosRota(origem, destino);
    return Rota(
      pontos: [origem, destino],
      distanciaMetros: 1200,
      duracaoSegundos: modo == ModoTransporte.aPe ? 900 : 240,
      simulado: true,
    );
  }
}
