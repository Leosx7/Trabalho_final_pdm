import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import '../services/mapa_service.dart';

enum AlvoBusca { origem, destino }

/// Estado da aba de mapas, independente dos widgets e do mapa nativo.
/// O serviço é injetado para permitir testes e demonstração sem rede.
class MapaController extends ChangeNotifier {
  static const centroInicial = LatLng(-5.0892, -42.8019);
  final ServicoMapa _service;

  MapaController({required ServicoMapa service}) : _service = service;

  LatLng _centro = centroInicial;
  LatLng? _origem;
  String? _nomeOrigem;
  LocalAcademia? _destino;
  AlvoBusca _alvo = AlvoBusca.destino;
  ModoTransporte _modo = ModoTransporte.carro;
  ResultadoBusca? _resultado;
  Rota? _rota;
  bool _buscando = false, _calculando = false, _descartado = false;
  String? _erroBusca, _erroRota;
  int _versaoBusca = 0, _versaoRota = 0;

  LatLng get centro => _centro;
  LatLng? get origem => _origem;
  String? get nomeOrigem => _nomeOrigem;
  LocalAcademia? get destino => _destino;
  AlvoBusca get alvo => _alvo;
  ModoTransporte get modo => _modo;
  ResultadoBusca? get resultado => _resultado;
  List<LocalAcademia> get locais => _resultado?.locais ?? const [];
  Rota? get rota => _rota;
  bool get buscando => _buscando;
  bool get calculando => _calculando;
  String? get erroBusca => _erroBusca;
  String? get erroRota => _erroRota;
  bool get podeCalcular => !_calculando && _origem != null &&
      _destino != null && _origem != _destino!.posicao;

  static String? validarBusca(String texto) {
    final v = texto.trim();
    return v.length < 3 || v.length > 150
        ? 'Digite entre 3 e 150 caracteres.'
        : null;
  }

  static List<LatLng> decodificarPolyline(String encoded) =>
      Rota.decodificarPolyline(encoded);

  void atualizarCentro(LatLng centro) {
    if (_descartado) return;
    _centro = centro;
  }

  void definirAlvo(AlvoBusca alvo) {
    if (_descartado || _alvo == alvo) return;
    _alvo = alvo;
    _invalidarBusca();
    notifyListeners();
  }

  void _invalidarBusca() {
    _versaoBusca++;
    _buscando = false;
    _resultado = null;
    _erroBusca = null;
  }

  void _invalidarRota() {
    _versaoRota++;
    _calculando = false;
    _rota = null;
    _erroRota = null;
  }

  void definirOrigem(LatLng ponto, {String? nome}) {
    if (_descartado) return;
    _origem = ponto;
    _nomeOrigem = nome;
    _invalidarBusca();
    _invalidarRota();
    notifyListeners();
  }

  void definirDestino(LocalAcademia local) {
    if (_descartado) return;
    _destino = local;
    _invalidarBusca();
    _invalidarRota();
    notifyListeners();
  }

  void selecionarLocal(LocalAcademia local) {
    if (_alvo == AlvoBusca.origem) {
      definirOrigem(local.posicao, nome: local.nome);
    } else {
      definirDestino(local);
    }
  }

  void definirModo(ModoTransporte modo) {
    if (_descartado || _modo == modo) return;
    _modo = modo;
    _invalidarRota();
    notifyListeners();
  }

  void limparOrigem() {
    if (_descartado) return;
    _origem = null;
    _nomeOrigem = null;
    _invalidarRota();
    notifyListeners();
  }

  void limparDestino() {
    if (_descartado) return;
    _destino = null;
    _invalidarRota();
    notifyListeners();
  }

  /// Chamar quando o texto for editado, para descartar buscas antigas.
  void limparBusca() {
    if (_descartado) return;
    _invalidarBusca();
    notifyListeners();
  }

  Future<void> buscar(String texto) async {
    if (_descartado) return;
    _invalidarBusca();
    final versao = _versaoBusca;
    _erroBusca = validarBusca(texto);
    if (_erroBusca != null) {
      notifyListeners();
      return;
    }
    final centro = _centro;
    _buscando = true;
    notifyListeners();
    try {
      final resultado = await _service.buscarLocais(texto.trim(), centro);
      if (!_descartado && versao == _versaoBusca) _resultado = resultado;
    } catch (erro) {
      if (!_descartado && versao == _versaoBusca) {
        _erroBusca = _mensagem(erro);
      }
    } finally {
      if (!_descartado && versao == _versaoBusca) {
        _buscando = false;
        notifyListeners();
      }
    }
  }

  Future<void> calcularRota({ServicoMapa? servicoSimulado}) async {
    if (_descartado || _calculando) return;
    _invalidarRota();
    final origem = _origem;
    final destino = _destino;
    if (origem == null || destino == null || origem == destino.posicao) {
      _erroRota = 'Selecione uma origem e um destino diferentes.';
      notifyListeners();
      return;
    }
    final versao = _versaoRota;
    final modo = _modo;
    _calculando = true;
    notifyListeners();
    try {
      final rota = await (servicoSimulado ?? _service).calcularRota(origem, destino.posicao, modo);
      if (!_descartado && versao == _versaoRota) _rota = rota;
    } catch (erro) {
      if (!_descartado && versao == _versaoRota) _erroRota = _mensagem(erro);
    } finally {
      if (!_descartado && versao == _versaoRota) {
        _calculando = false;
        notifyListeners();
      }
    }
  }

  static String _mensagem(Object erro) {
    if (erro is MapaServiceException) return erro.mensagem;
    if (erro is FormatException) return 'Resposta de mapas inválida.';
    return 'Não foi possível concluir a consulta. Tente novamente.';
  }

  @override
  void dispose() {
    _descartado = true;
    _versaoBusca++;
    _versaoRota++;
    super.dispose();
  }
}
