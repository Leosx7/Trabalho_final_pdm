import 'package:flutter_test/flutter_test.dart';
import 'package:treino_em_dia/config/maps_config.dart';
import 'package:treino_em_dia/models/coordenada_mapa.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_mock.dart';

void main() {
  test('modo demo bloqueia consultas reais mesmo com mapa configurado', () {
    const config = MapsConfig(demonstracao: true, mapsConfigurado: true);
    expect(config.permitirConsultasReais, isFalse);
    expect(const MapsConfig().permitirConsultasReais, isFalse);
    expect(
      const MapsConfig(mapsConfigurado: true).permitirConsultasReais,
      isTrue,
    );
  });

  test('configuração Android exige chave e SHA-1 válido', () {
    const config = MapsConfig(
      androidServicesKey: 'chave-ficticia-de-teste',
      androidCertSha1: 'ab:ab:ab:ab:ab:ab:ab:ab:ab:ab:'
          'ab:ab:ab:ab:ab:ab:ab:ab:ab:ab',
    );
    expect(config.androidCertSha1Normalizado, List.filled(20, 'AB').join());
    expect(config.androidConfigurado, isTrue);
    expect(const MapsConfig(androidServicesKey: 'teste').androidConfigurado,
        isFalse);
    expect(const MapsConfig().iosConfigurado, isFalse);
  });

  test('coordenadas inválidas são rejeitadas em qualquer build', () {
    expect(() => CoordenadaMapa(91, 0), throwsFormatException);
    expect(() => CoordenadaMapa(0, -181), throwsFormatException);
    expect(() => CoordenadaMapa(double.nan, 0), throwsFormatException);
    expect(CoordenadaMapa(1, 2), CoordenadaMapa(1, 2));
  });

  test('mock identifica dados fictícios e mantém coordenadas válidas', () async {
    const service = MapaServiceMock();
    final resultado = await service.buscarLocais('academia', CoordenadaMapa(90, 180));
    expect(resultado.simulado, isTrue);
    expect(resultado.locais.single.posicao, CoordenadaMapa(90, 180));
    final rota = await service.calcularRota(
      CoordenadaMapa(0, 0),
      CoordenadaMapa(0, 1),
      ModoTransporte.aPe,
    );
    expect(rota.simulado, isTrue);
    expect(rota.pontos.length, 2);
    expect(rota.duracaoSegundos, 900);
  });

  test('mock rejeita texto curto e pontos coincidentes', () async {
    const service = MapaServiceMock();
    final ponto = CoordenadaMapa(0, 0);
    await expectLater(
      service.buscarLocais('a', ponto),
      throwsA(isA<MapaServiceException>()),
    );
    await expectLater(
      service.calcularRota(ponto, CoordenadaMapa(0, 0), ModoTransporte.carro),
      throwsA(isA<MapaServiceException>()),
    );
  });
}
