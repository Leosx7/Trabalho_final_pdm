import 'package:shared_preferences/shared_preferences.dart';
import 'mapa_service.dart';

enum TipoConsultaMapa {
  busca(30), rota(20);
  final int limite;
  const TipoConsultaMapa(this.limite);
}

abstract interface class ArmazenamentoLimiteMapa {
  Future<String?> ler(String chave);
  Future<void> gravar(String chave, String valor);
}

class PreferenciasLimiteMapa implements ArmazenamentoLimiteMapa {
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();
  @override
  Future<String?> ler(String chave) => _prefs.getString(chave);
  @override
  Future<void> gravar(String chave, String valor) => _prefs.setString(chave, valor);
}

/// Limite de cortesia no dispositivo, não uma barreira de segurança.
/// Serializa reservas no mesmo isolate, inclusive entre sessões da tela.
class LimiteMapas {
  final ArmazenamentoLimiteMapa armazenamento;
  final DateTime Function() agora;
  final String uid;
  static Future<void> _fila = Future<void>.value();

  LimiteMapas({
    required this.uid,
    required this.armazenamento,
    DateTime Function()? agora,
  }) : agora = agora ?? DateTime.now;

  Future<void> reservar(TipoConsultaMapa tipo) {
    final anterior = _fila;
    final reserva = anterior.then((_) => _reservar(tipo));
    _fila = reserva.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return reserva;
  }

  Future<void> _reservar(TipoConsultaMapa tipo) async {
    if (uid.trim().isEmpty) {
      throw const MapaServiceException('Entre na conta para consultar mapas.');
    }
    // UTC evita mudanças de fuso. Guarda somente data e contador.
    final dia = agora().toUtc().toIso8601String().substring(0, 10);
    final chave = 'mapas.v1.${Uri.encodeComponent(uid)}.${tipo.name}';
    try {
      final registro = await armazenamento.ler(chave);
      var contador = 0;
      if (registro != null) {
        final partes = registro.split('|');
        final data = partes.length == 2 ? DateTime.tryParse(partes[0]) : null;
        final valor = partes.length == 2 ? int.tryParse(partes[1]) : null;
        if (data == null || valor == null || valor < 0 || partes[0].length != 10) {
          throw const FormatException('Contador inválido.');
        }
        if (partes[0].compareTo(dia) > 0) {
          throw const MapaServiceException('Confira a data do dispositivo.');
        }
        if (partes[0] == dia) contador = valor;
      }
      if (contador >= tipo.limite) {
        throw MapaServiceException(
          'Limite diário local de ${tipo.limite} ${tipo == TipoConsultaMapa.busca ? "buscas" : "rotas"} atingido. Tente amanhã (UTC).',
        );
      }
      // Reserva antes da chamada. Falhas externas também podem consumir cota.
      await armazenamento.gravar(chave, '$dia|${contador + 1}');
    } on MapaServiceException {
      rethrow;
    } catch (_) {
      throw const MapaServiceException('Não foi possível verificar o limite local de mapas.');
    }
  }
}
