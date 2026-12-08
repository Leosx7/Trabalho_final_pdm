import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/models/local_academia.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/limite_mapas.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_limitado.dart';

class Memoria implements ArmazenamentoLimiteMapa {
  final dados = <String, String>{};
  bool falhar = false;
  @override
  Future<String?> ler(String chave) async => dados[chave];
  @override
  Future<void> gravar(String chave, String valor) async {
    if (falhar) throw StateError('falha');
    dados[chave] = valor;
  }
}

class ServicoFake implements ServicoMapa {
  int chamadas = 0;
  final pendente = Completer<ResultadoBusca>();
  @override
  Future<ResultadoBusca> buscarLocais(String texto, CoordenadaMapa centro) {
    chamadas++;
    return pendente.future;
  }
  @override
  Future<Rota> calcularRota(CoordenadaMapa origem, CoordenadaMapa destino, ModoTransporte modo) =>
      throw UnimplementedError();
}

void main() {
  test('limites independentes, persistência, mudança de dia e conta', () async {
    final memoria = Memoria();
    var data = DateTime.utc(2026, 12, 5);
    LimiteMapas criar(String uid) => LimiteMapas(uid: uid, armazenamento: memoria, agora: () => data);
    final limite = criar('a');
    for (var i = 0; i < 30; i++) {
      await limite.reservar(TipoConsultaMapa.busca);
    }
    await expectLater(criar('a').reservar(TipoConsultaMapa.busca), throwsA(isA<MapaServiceException>()));
    for (var i = 0; i < 20; i++) {
      await limite.reservar(TipoConsultaMapa.rota);
    }
    await expectLater(limite.reservar(TipoConsultaMapa.rota), throwsA(isA<MapaServiceException>()));
    await criar('b').reservar(TipoConsultaMapa.busca);
    data = DateTime.utc(2026, 12, 6);
    await limite.reservar(TipoConsultaMapa.busca);
    expect(memoria.dados.values, contains('2026-12-06|1'));
    data = DateTime.utc(2026, 12, 5);
    await expectLater(limite.reservar(TipoConsultaMapa.busca), throwsA(isA<MapaServiceException>()));
  });

  test('reservas concorrentes não perdem contagem', () async {
    final memoria = Memoria();
    final limite = LimiteMapas(uid: 'a', armazenamento: memoria);
    await Future.wait(List.generate(30, (_) => limite.reservar(TipoConsultaMapa.busca)));
    expect(memoria.dados.values.single.endsWith('|30'), isTrue);
  });

  test('falha de persistência impede consulta externa', () async {
    final memoria = Memoria()..falhar = true;
    final fake = ServicoFake();
    final service = MapaServiceLimitado(interno: fake, limite: LimiteMapas(uid: 'a', armazenamento: memoria));
    await expectLater(service.buscarLocais('academia', CoordenadaMapa(0, 0)), throwsA(isA<MapaServiceException>()));
    expect(fake.chamadas, 0);
  });

  test('validação e concorrência entre sessões não consomem reservas extras', () async {
    final memoria = Memoria();
    final fake = ServicoFake();
    final limite = LimiteMapas(uid: 'a', armazenamento: memoria);
    final a = MapaServiceLimitado(interno: fake, limite: limite);
    final b = MapaServiceLimitado(interno: fake, limite: limite);
    final p = CoordenadaMapa(0, 0);
    await expectLater(a.buscarLocais('x', p), throwsA(isA<MapaServiceException>()));
    expect(memoria.dados, isEmpty);
    final futuro = a.buscarLocais('academia', p);
    await expectLater(b.buscarLocais('academia', p), throwsA(isA<MapaServiceException>()));
    fake.pendente.complete(ResultadoBusca(locais: [], simulado: false));
    await futuro;
    expect(fake.chamadas, 1);
    expect(memoria.dados.values.single.endsWith('|1'), isTrue);
  });
}
