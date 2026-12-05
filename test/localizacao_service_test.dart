import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/services/localizacao_service.dart';

void main() {
  test('plataforma nativa não suportada não solicita localização', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await expectLater(
      const LocalizacaoService().obterAtual(),
      throwsA(isA<LocalizacaoException>().having(
        (e) => e.mensagem,
        'mensagem',
        'Localização indisponível nesta plataforma.',
      )),
    );
  }, skip: kIsWeb);
}
