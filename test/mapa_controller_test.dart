import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:treino_em_dia/controllers/mapa_controller.dart';
import 'package:treino_em_dia/models/local_academia.dart';
import 'package:treino_em_dia/models/rota.dart';
import 'package:treino_em_dia/services/mapa_service.dart';
import 'package:treino_em_dia/services/mapa_service_mock.dart';

const origem = LatLng(-5, -42);
const destino = LocalAcademia(
  id: 'teste', nome: 'Academia fictícia', endereco: 'Rua fictícia',
  posicao: LatLng(-5.01, -42.01),
);

ResultadoBusca resultado([List<LocalAcademia> locais = const [destino]]) =>
    ResultadoBusca(locais: locais, simulado: true);

Rota rotaTeste() => Rota(
  pontos: [origem, destino.posicao],
  distanciaMetros: 1200,
  duracaoSegundos: 240,
  simulado: true,
);

class ServicoControlado implements ServicoMapa {
  final buscas = <Completer<ResultadoBusca>>[];
  final rotas = <Completer<Rota>>[];
  LatLng? centroEnviado;

  @override
  Future<ResultadoBusca> buscarLocais(String texto, LatLng centro) {
    centroEnviado = centro;
    final c = Completer<ResultadoBusca>();
    buscas.add(c);
    return c.future;
  }

  @override
  Future<Rota> calcularRota(LatLng origem, LatLng destino, ModoTransporte modo) {
    final c = Completer<Rota>();
    rotas.add(c);
    return c.future;
  }
}

void main() {
  late ServicoControlado servico;
  late MapaController controller;

  setUp(() {
    servico = ServicoControlado();
    controller = MapaController(service: servico);
  });
  tearDown(() => controller.dispose());

  test('valida consulta antes de chamar serviço', () async {
    for (final texto in ['', '  ', 'ab', List.filled(151, 'a').join()]) {
      await controller.buscar(texto);
      expect(controller.erroBusca, isNotNull);
      expect(controller.buscando, isFalse);
    }
    expect(servico.buscas, isEmpty);
  });

  test('busca usa centro, apresenta carregamento e resultado vazio', () async {
    controller.atualizarCentro(origem);
    final pendente = controller.buscar('academia');
    expect(controller.buscando, isTrue);
    expect(servico.centroEnviado, origem);
    servico.buscas.single.complete(resultado([]));
    await pendente;
    expect(controller.buscando, isFalse);
    expect(controller.resultado, isNotNull);
    expect(controller.locais, isEmpty);
    expect(controller.erroBusca, isNull);
  });

  test('descarta resposta antiga quando o texto muda', () async {
    final antiga = controller.buscar('academia');
    controller.limparBusca();
    final nova = controller.buscar('endereço');
    servico.buscas.first.complete(resultado());
    await antiga;
    expect(controller.buscando, isTrue);
    expect(controller.resultado, isNull);
    servico.buscas.last.complete(resultado([]));
    await nova;
    expect(controller.buscando, isFalse);
    expect(controller.locais, isEmpty);
  });

  test('seleciona origem e destino conforme o alvo', () {
    controller.definirAlvo(AlvoBusca.origem);
    controller.selecionarLocal(destino);
    expect(controller.origem, destino.posicao);
    expect(controller.nomeOrigem, destino.nome);
    controller.definirAlvo(AlvoBusca.destino);
    controller.selecionarLocal(destino);
    expect(controller.destino, destino);
    expect(controller.podeCalcular, isFalse);
    controller.definirOrigem(origem);
    expect(controller.podeCalcular, isTrue);
  });

  test('invalida rota pendente ao mudar modo de transporte', () async {
    controller.definirOrigem(origem);
    controller.definirDestino(destino);
    final pendente = controller.calcularRota();
    expect(controller.calculando, isTrue);
    controller.definirModo(ModoTransporte.aPe);
    servico.rotas.single.complete(rotaTeste());
    await pendente;
    expect(controller.rota, isNull);
    expect(controller.calculando, isFalse);
    expect(controller.podeCalcular, isTrue);
  });

  test('serviço simulado calcula sem invocar serviço principal', () async {
    controller.definirOrigem(origem);
    controller.definirDestino(destino);
    await controller.calcularRota(servicoSimulado: const MapaServiceMock());
    expect(controller.rota?.simulado, isTrue);
    expect(controller.rota?.distanciaMetros, 1200);
    expect(servico.rotas, isEmpty);
    controller.limparOrigem();
    expect(controller.rota, isNull);
    expect(controller.podeCalcular, isFalse);
  });

  test('erros de busca e rota não exibem detalhes internos', () async {
    final busca = controller.buscar('academia');
    servico.buscas.single.completeError(StateError('detalhe privado'));
    await busca;
    expect(controller.erroBusca, isNot(contains('detalhe privado')));
    expect(controller.buscando, isFalse);
    controller.definirOrigem(origem);
    controller.definirDestino(destino);
    final rota = controller.calcularRota();
    servico.rotas.single.completeError(
      const MapaServiceException('Limite de consultas atingido.'),
    );
    await rota;
    expect(controller.erroRota, 'Limite de consultas atingido.');
    expect(controller.calculando, isFalse);
  });

  test('descarta retorno de busca após dispose', () async {
    final outro = MapaController(service: servico);
    final busca = outro.buscar('academia');
    outro.dispose();
    servico.buscas.single.complete(resultado());
    await busca;
    expect(outro.resultado, isNull);
  });
}
