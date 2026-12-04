import 'package:cloud_functions/cloud_functions.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';

abstract interface class ServicoMapa {
  Future<ResultadoBusca> buscarLocais(String texto, LatLng centro);
  Future<Rota> calcularRota(LatLng origem, LatLng destino, ModoTransporte modo);
}

class MapaServiceException implements Exception {
  final String mensagem;
  const MapaServiceException(this.mensagem);
}

class MapaService implements ServicoMapa {
  static const regiao = 'us-central1';
  final Future<Object?> Function(String, Map<String, dynamic>) _transporte;

  MapaService({
    FirebaseFunctions? functions,
    Future<Object?> Function(String, Map<String, dynamic>)? chamar,
  }) : assert(functions == null || chamar == null),
       _transporte = chamar ?? ((nome, argumentos) async {
         final instancia = functions ?? FirebaseFunctions.instanceFor(region: regiao);
         final resposta = await instancia.httpsCallable(
           nome,
           options: HttpsCallableOptions(timeout: const Duration(seconds: 35)),
         ).call<dynamic>(argumentos);
         return resposta.data;
       });

  static Map<String, double> _coord(LatLng ponto) => {
    'lat': ponto.latitude,
    'lng': ponto.longitude,
  };

  Future<Map<dynamic, dynamic>> _chamar(
    String nome, Map<String, dynamic> argumentos,
  ) async {
    try {
      final dados = await _transporte(nome, argumentos);
      if (dados is! Map) {
        throw const MapaServiceException('Resposta de mapas inválida.');
      }
      return dados;
    } on FirebaseFunctionsException catch (erro) {
      // Não exibir detalhes internos, URLs ou dados da requisição.
      final mensagem = switch (erro.code) {
        'unauthenticated' => 'Entre na sua conta novamente.',
        'permission-denied' => 'Você não tem permissão para esta consulta.',
        'invalid-argument' => 'Confira os dados informados.',
        'resource-exhausted' => 'Limite de consultas atingido. Tente mais tarde.',
        'not-found' => 'Nenhuma rota encontrada.',
        'failed-precondition' => 'Serviço de mapas não configurado.',
        'unavailable' || 'deadline-exceeded' =>
          'Serviço de mapas indisponível. Tente novamente.',
        _ => 'Não foi possível concluir a consulta.',
      };
      throw MapaServiceException(mensagem);
    }
  }

  @override
  Future<ResultadoBusca> buscarLocais(String texto, LatLng centro) async {
    final dados = await _chamar('buscarLocais', {
      'texto': texto.trim(),
      'centro': _coord(centro),
    });
    return ResultadoBusca.fromMap(dados);
  }

  @override
  Future<Rota> calcularRota(
    LatLng origem, LatLng destino, ModoTransporte modo,
  ) async {
    final dados = await _chamar('calcularRota', {
      'origem': _coord(origem),
      'destino': _coord(destino),
      'modo': modo.codigo,
    });
    return Rota.fromMap(dados);
  }
}
