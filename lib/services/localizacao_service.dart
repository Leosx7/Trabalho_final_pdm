import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../models/coordenada_mapa.dart';

class LocalizacaoException implements Exception {
  final String mensagem;
  const LocalizacaoException(this.mensagem);
}

/// Consulta pontual iniciada por ação explícita do usuário.
/// Não mantém streams nem solicita acesso em segundo plano.
class LocalizacaoService {
  const LocalizacaoService();

  Future<CoordenadaMapa> obterAtual() async {
    try {
      if (!kIsWeb &&
          defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS) {
        throw const LocalizacaoException(
          'Localização indisponível nesta plataforma.',
        );
      }
      if (!kIsWeb && !await Geolocator.isLocationServiceEnabled()) {
        throw const LocalizacaoException('Ative a localização do dispositivo.');
      }
      // Na Web, getCurrentPosition solicita acesso quando necessário.
      if (!kIsWeb) {
        var permissao = await Geolocator.checkPermission();
        if (permissao == LocationPermission.denied) {
          permissao = await Geolocator.requestPermission();
        }
        if (permissao == LocationPermission.deniedForever) {
          throw const LocalizacaoException(
            'Permissão bloqueada. Habilite a localização nas configurações.',
          );
        }
        if (permissao != LocationPermission.whileInUse &&
            permissao != LocationPermission.always) {
          throw const LocalizacaoException('Permissão de localização negada.');
        }
      }
      final posicao = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      ).timeout(const Duration(seconds: 20));
      return CoordenadaMapa(posicao.latitude, posicao.longitude);
    } on LocalizacaoException {
      rethrow;
    } on PermissionDeniedException {
      throw const LocalizacaoException('Permissão de localização negada.');
    } on LocationServiceDisabledException {
      throw const LocalizacaoException('Ative a localização do dispositivo.');
    } on TimeoutException {
      throw const LocalizacaoException(
        'Não foi possível obter a localização a tempo.',
      );
    } catch (_) {
      throw const LocalizacaoException(
        'Localização indisponível. Informe a origem manualmente.',
      );
    }
  }
}
