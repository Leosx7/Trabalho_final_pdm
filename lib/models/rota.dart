import 'package:google_maps_flutter/google_maps_flutter.dart';

enum ModoTransporte {
  carro('DRIVE'),
  aPe('WALK');

  final String codigo;
  const ModoTransporte(this.codigo);
}

class Rota {
  final List<LatLng> pontos;
  final int distanciaMetros, duracaoSegundos;
  final bool simulado;

  Rota({
    required Iterable<LatLng> pontos,
    required this.distanciaMetros,
    required this.duracaoSegundos,
    required this.simulado,
  }) : pontos = List.unmodifiable(pontos) {
    if (this.pontos.length < 2 || distanciaMetros < 0 || duracaoSegundos < 0) {
      throw const FormatException('Rota inválida.');
    }
  }

  factory Rota.fromMap(Map<dynamic, dynamic> dados) {
    final distancia = dados['distancia'];
    final duracao = dados['duracao'];
    final polyline = dados['polyline'];
    final simulado = dados['simulado'];
    if (!_inteiroValido(distancia) || !_inteiroValido(duracao) ||
        polyline is! String || simulado is! bool) {
      throw const FormatException('Resposta de rota inválida.');
    }
    return Rota(
      pontos: decodificarPolyline(polyline),
      distanciaMetros: (distancia as num).toInt(),
      duracaoSegundos: (duracao as num).toInt(),
      simulado: simulado,
    );
  }

  static bool _inteiroValido(Object? valor) =>
      valor is num && valor.isFinite && valor >= 0 &&
      valor <= 9007199254740991 && valor == valor.truncate();

  /// Decodifica o formato de polilinha do Google com precisão de cinco casas.
  static List<LatLng> decodificarPolyline(String encoded) {
    if (encoded.isEmpty || encoded.length > 200000) {
      throw const FormatException('Polilinha inválida.');
    }
    var indice = 0;
    var lat = 0;
    var lng = 0;
    final pontos = <LatLng>[];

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
      pontos.add(LatLng(lat / 1e5, lng / 1e5));
    }
    if (pontos.length < 2) {
      throw const FormatException('Rota sem pontos suficientes.');
    }
    return List.unmodifiable(pontos);
  }
}
