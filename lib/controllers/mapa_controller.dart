import 'package:flutter/foundation.dart';
import '../models/coordenada_mapa.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import '../services/mapa_service.dart';
import '../services/localizacao_service.dart';

enum AlvoBusca { origem, destino }

class MapaController extends ChangeNotifier {
  static final centroInicial = CoordenadaMapa(-5.0892, -42.8019);
  final ServicoMapa service;
  final Future<CoordenadaMapa> Function() localizar;
  MapaController({required this.service, required this.localizar});

  CoordenadaMapa centro = centroInicial;
  CoordenadaMapa? origem;
  String? nomeOrigem;
  LocalAcademia? destino;
  AlvoBusca alvo = AlvoBusca.destino;
  ModoTransporte modo = ModoTransporte.carro;
  ResultadoBusca? resultado;
  Rota? rota;
  String? erroBusca, erroRota, erroLocalizacao;
  bool buscando = false, calculando = false, localizando = false;
  bool _descartado = false;
  int _busca = 0, _rota = 0, _localizacao = 0;

  bool get podeCalcular => !calculando && origem != null &&
      destino != null && origem != destino!.posicao;

  void atualizarCentro(CoordenadaMapa ponto) {
    if (!_descartado) centro = ponto;
  }

  void limparBusca() {
    if (_descartado) return;
    _busca++;
    buscando = false;
    resultado = null;
    erroBusca = null;
    notifyListeners();
  }

  void _invalidarRota() {
    _rota++;
    calculando = false;
    rota = null;
    erroRota = null;
  }

  void definirAlvo(AlvoBusca valor) {
    if (_descartado || alvo == valor) return;
    alvo = valor;
    limparBusca();
  }

  void definirOrigem(CoordenadaMapa ponto, {String? nome}) {
    if (_descartado) return;
    _localizacao++;
    localizando = false;
    erroLocalizacao = null;
    origem = ponto;
    nomeOrigem = nome;
    _invalidarRota();
    limparBusca();
  }

  void definirDestino(LocalAcademia local) {
    if (_descartado) return;
    destino = local;
    _invalidarRota();
    limparBusca();
  }

  void selecionarLocal(LocalAcademia local) {
    if (alvo == AlvoBusca.origem) {
      definirOrigem(local.posicao, nome: local.nome);
    } else {
      definirDestino(local);
    }
  }

  void limparOrigem() {
    if (_descartado) return;
    _localizacao++;
    localizando = false;
    erroLocalizacao = null;
    origem = null;
    nomeOrigem = null;
    _invalidarRota();
    notifyListeners();
  }

  void limparDestino() {
    if (_descartado) return;
    destino = null;
    _invalidarRota();
    notifyListeners();
  }

  void definirModo(ModoTransporte valor) {
    if (_descartado || modo == valor) return;
    modo = valor;
    _invalidarRota();
    notifyListeners();
  }

  Future<void> buscar(String texto) async {
    if (_descartado || buscando) return;
    final versao = ++_busca;
    resultado = null;
    erroBusca = null;
    buscando = true;
    notifyListeners();
    try {
      final consulta = validarTextoBusca(texto);
      final dados = await service.buscarLocais(consulta, centro);
      if (!_descartado && versao == _busca) resultado = dados;
    } catch (e) {
      if (!_descartado && versao == _busca) erroBusca = _mensagem(e);
    } finally {
      if (!_descartado && versao == _busca) {
        buscando = false;
        notifyListeners();
      }
    }
  }

  Future<void> usarLocalizacao() async {
    if (_descartado || localizando) return;
    final versao = ++_localizacao;
    localizando = true;
    erroLocalizacao = null;
    notifyListeners();
    try {
      final ponto = await localizar();
      if (!_descartado && versao == _localizacao) {
        centro = ponto;
        definirOrigem(ponto, nome: 'Localização atual');
      }
    } catch (e) {
      if (!_descartado && versao == _localizacao) {
        erroLocalizacao = e is LocalizacaoException
            ? e.mensagem : 'Não foi possível obter a localização.';
      }
    } finally {
      if (!_descartado && versao == _localizacao) {
        localizando = false;
        notifyListeners();
      }
    }
  }

  Future<void> calcularRota() async {
    if (_descartado || calculando) return;
    if (!podeCalcular) {
      erroRota = 'Selecione uma origem e um destino diferentes.';
      notifyListeners();
      return;
    }
    final versao = ++_rota;
    rota = null;
    erroRota = null;
    calculando = true;
    notifyListeners();
    try {
      final dados = await service.calcularRota(origem!, destino!.posicao, modo);
      if (!_descartado && versao == _rota) rota = dados;
    } catch (e) {
      if (!_descartado && versao == _rota) erroRota = _mensagem(e);
    } finally {
      if (!_descartado && versao == _rota) {
        calculando = false;
        notifyListeners();
      }
    }
  }

  static String _mensagem(Object erro) => erro is MapaServiceException
      ? erro.mensagem : 'Não foi possível concluir a consulta.';

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
