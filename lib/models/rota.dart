import 'coordenada_mapa.dart';

enum ModoTransporte {
  carro('DRIVE'),
  aPe('WALK');

  final String codigo;
  const ModoTransporte(this.codigo);
}

class Rota {
  final List<CoordenadaMapa> pontos;
  final int distanciaMetros, duracaoSegundos;
  final bool simulado;

  Rota({
    required Iterable<CoordenadaMapa> pontos,
    required this.distanciaMetros,
    required this.duracaoSegundos,
    required this.simulado,
  }) : pontos = List.unmodifiable(pontos) {
    if (this.pontos.length < 2 ||
        distanciaMetros < 0 ||
        duracaoSegundos < 0) {
      throw const FormatException('Rota inválida.');
    }
  }
}
