import 'coordenada_mapa.dart';

class LocalAcademia {
  final String id, nome, endereco;
  final CoordenadaMapa posicao;

  LocalAcademia({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.posicao,
  }) {
    if (id.trim().isEmpty || nome.trim().isEmpty) {
      throw const FormatException('Local inválido.');
    }
  }

  double get latitude => posicao.latitude;
  double get longitude => posicao.longitude;
}

class ResultadoBusca {
  final List<LocalAcademia> locais;
  final bool simulado;

  ResultadoBusca({
    required Iterable<LocalAcademia> locais,
    required this.simulado,
  }) : locais = List.unmodifiable(locais);
}
