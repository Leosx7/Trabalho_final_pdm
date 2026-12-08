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

  /// Duração protobuf em segundos, com até nove casas decimais.
  /// Arredonda para cima para não subestimar uma fração de segundo.
  static int decodificarDuracao(String valor) {
    final match = RegExp(r'^([0-9]{1,12})(?:\.([0-9]{1,9}))?s$')
        .firstMatch(valor);
    if (match == null || match.end != valor.length) {
      throw const FormatException('Duração inválida.');
    }
    final segundos = int.parse(match.group(1)!);
    final fracao = int.parse(match.group(2) ?? '0');
    if (segundos > 315576000000 ||
        (segundos == 315576000000 && fracao != 0)) {
      throw const FormatException('Duração inválida.');
    }
    return segundos + (fracao == 0 ? 0 : 1);
  }

  /// Polilinha codificada do Google (precisão de cinco casas decimais).
  /// Limita comprimento e grupos para evitar processamento excessivo.
  static List<CoordenadaMapa> decodificarPolyline(String encoded) {
    if (encoded.isEmpty || encoded.length > 200000) {
      throw const FormatException('Polilinha inválida.');
    }
    var indice = 0;
    var lat = 0;
    var lng = 0;
    final pontos = <CoordenadaMapa>[];

    int ler() {
      var valor = 0;
      var fator = 1;
      for (var grupo = 0; grupo < 6; grupo++) {
        if (indice >= encoded.length) {
          throw const FormatException('Polilinha incompleta.');
        }
        final b = encoded.codeUnitAt(indice++) - 63;
        if (b < 0 || b > 63) {
          throw const FormatException('Polilinha inválida.');
        }
        valor += (b & 31) * fator;
        if (b < 32) {
          return valor.isOdd ? -(valor ~/ 2) - 1 : valor ~/ 2;
        }
        fator *= 32;
      }
      throw const FormatException('Polilinha inválida.');
    }

    while (indice < encoded.length) {
      lat += ler();
      lng += ler();
      if (lat.abs() > 9000000 || lng.abs() > 18000000) {
        throw const FormatException('Coordenadas da rota inválidas.');
      }
      pontos.add(CoordenadaMapa(lat / 1e5, lng / 1e5));
    }
    if (pontos.length < 2) {
      throw const FormatException('Rota sem pontos suficientes.');
    }
    return List.unmodifiable(pontos);
  }
}
