import 'package:google_maps_flutter/google_maps_flutter.dart';

class LocalAcademia {
  final String id, nome, endereco;
  final LatLng posicao;

  const LocalAcademia({
    required this.id,
    required this.nome,
    required this.endereco,
    required this.posicao,
  });

  double get latitude => posicao.latitude;
  double get longitude => posicao.longitude;

  factory LocalAcademia.fromMap(Map<dynamic, dynamic> dados) {
    final id = dados['id'];
    final nome = dados['nome'];
    final endereco = dados['endereco'];
    final lat = dados['lat'];
    final lng = dados['lng'];
    if (id is! String || id.isEmpty ||
        nome is! String || nome.isEmpty || endereco is! String ||
        lat is! num || lng is! num ||
        !lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
      throw const FormatException('Local inválido.');
    }
    return LocalAcademia(
      id: id,
      nome: nome,
      endereco: endereco,
      posicao: LatLng(lat.toDouble(), lng.toDouble()),
    );
  }
}

/// Mantém o indicador de dados fictícios retornado pelo backend.
class ResultadoBusca {
  final List<LocalAcademia> locais;
  final bool simulado;

  ResultadoBusca({required Iterable<LocalAcademia> locais, required this.simulado})
      : locais = List.unmodifiable(locais);

  factory ResultadoBusca.fromMap(Map<dynamic, dynamic> dados) {
    final locais = dados['locais'];
    final simulado = dados['simulado'];
    if (locais is! List || locais.length > 10 || simulado is! bool) {
      throw const FormatException('Resposta de busca inválida.');
    }
    return ResultadoBusca(
      locais: locais.map((local) {
        if (local is! Map) throw const FormatException('Local inválido.');
        return LocalAcademia.fromMap(local);
      }),
      simulado: simulado,
    );
  }
}
