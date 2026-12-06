import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../config/maps_config.dart';
import '../controllers/mapa_controller.dart';
import '../models/coordenada_mapa.dart';
import '../models/rota.dart';
import '../services/localizacao_service.dart';
import '../services/mapa_service_factory.dart';
import '../utils/maps_loader.dart';
import 'components/componentes.dart';
import 'components/componentes_mapa.dart';

class MapaView extends StatefulWidget {
  final MapsConfig config;
  final String uid;
  const MapaView({
    super.key,
    this.uid = '',
    this.config = const MapsConfig.fromEnvironment(),
  });

  @override
  State<MapaView> createState() => _MapaViewState();
}

class _MapaViewState extends State<MapaView> {
  late final SessaoServicoMapa _sessao;
  late final MapaController _c;
  final _texto = TextEditingController();
  GoogleMapController? _mapa;
  bool _mapaPronto = false, _carregando = false;
  String? _erroMapa;

  bool get _suportado => kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  bool get _habilitado => widget.config.demonstracao ||
      (widget.config.permitirConsultasReais && _suportado &&
       widget.uid.trim().isNotEmpty &&
       (kIsWeb || (defaultTargetPlatform == TargetPlatform.android
           ? widget.config.androidConfigurado : widget.config.iosConfigurado)));

  @override
  void initState() {
    super.initState();
    _sessao = criarServicoMapa(config: widget.config, uid: widget.uid);
    _c = MapaController(
      service: _sessao.service,
      localizar: widget.config.demonstracao
          ? () async => MapaController.centroInicial
          : const LocalizacaoService().obterAtual,
    );
    if (!widget.config.demonstracao && _habilitado) _carregar();
  }

  Future<void> _carregar() async {
    _carregando = true;
    final ok = await carregarMaps();
    if (!mounted) return;
    setState(() {
      _mapaPronto = ok;
      _carregando = false;
      _erroMapa = ok ? null : 'Não foi possível carregar o Google Maps. Confira a configuração.';
    });
  }

  static LatLng _latLng(CoordenadaMapa p) => LatLng(p.latitude, p.longitude);
  static CoordenadaMapa _coordenada(LatLng p) =>
      CoordenadaMapa(p.latitude, p.longitude);

  Future<void> _centralizar(CoordenadaMapa ponto) async {
    _c.atualizarCentro(ponto);
    try {
      await _mapa?.animateCamera(CameraUpdate.newLatLng(_latLng(ponto)));
    } catch (_) {
      // O mapa pode ter sido descartado durante a animação.
    }
  }

  Future<void> _localizar() async {
    await _c.usarLocalizacao();
    if (mounted && _c.erroLocalizacao == null && _c.origem != null) {
      await _centralizar(_c.origem!);
    }
  }

  Future<void> _calcular() async {
    await _c.calcularRota();
    if (!mounted) return;
    final rota = _c.rota;
    final mapa = _mapa;
    if (rota == null || rota.simulado || mapa == null) return;
    var sul = 90.0, norte = -90.0, oeste = 180.0, leste = -180.0;
    for (final p in rota.pontos) {
      if (p.latitude < sul) sul = p.latitude;
      if (p.latitude > norte) norte = p.latitude;
      if (p.longitude < oeste) oeste = p.longitude;
      if (p.longitude > leste) leste = p.longitude;
    }
    try {
      if (sul == norte && oeste == leste) {
        await mapa.animateCamera(CameraUpdate.newLatLngZoom(LatLng(sul, oeste), 15));
      } else {
        await mapa.animateCamera(CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: LatLng(sul, oeste), northeast: LatLng(norte, leste)),
          48,
        ));
      }
    } catch (_) {
      // A rota continua visível mesmo se a câmera não puder ser ajustada.
    }
  }

  Widget _painelMapa() {
    if (_carregando) {
      return const SizedBox(height: 260, child: Center(child: CircularProgressIndicator()));
    }
    if (!_mapaPronto) {
      return EsquemaMapa(origem: _c.origem, destino: _c.destino?.posicao, rota: _c.rota);
    }
    return SizedBox(
      height: 320,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: _latLng(_c.centro), zoom: 13),
          onMapCreated: (controller) { if (mounted) _mapa = controller; },
          onCameraMove: (pos) => _c.atualizarCentro(_coordenada(pos.target)),
          onTap: (ponto) => _c.definirOrigem(_coordenada(ponto)),
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          markers: {
            if (_c.origem != null)
              Marker(markerId: const MarkerId('origem'), position: _latLng(_c.origem!),
                infoWindow: const InfoWindow(title: 'Origem')),
            if (_c.destino != null)
              Marker(markerId: const MarkerId('destino'), position: _latLng(_c.destino!.posicao),
                infoWindow: InfoWindow(title: _c.destino!.nome)),
          },
          polylines: {
            if (_c.rota != null && !_c.rota!.simulado)
              Polyline(polylineId: const PolylineId('rota'),
                points: _c.rota!.pontos.map(_latLng).toList(),
                color: Colors.blue, width: 5),
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) => ConteudoPagina(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Academias', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (widget.config.demonstracao)
            const AvisoMapa('Modo demonstração: locais e rotas fictícios, sem consultas de mapas ou GPS.'),
          if (!_habilitado)
            const AvisoMapa('Mapas não configurados ou indisponíveis nesta plataforma.'),
          if (_habilitado && !widget.config.demonstracao)
            const AvisoMapa('Limites locais por conta: 30 buscas e 20 rotas por dia (UTC). Consultas reais enviam dados ao Google Maps.'),
          if (_erroMapa != null) AvisoMapa(_erroMapa!),
          _painelMapa(),
          const SizedBox(height: 12),
          if (_mapaPronto) const Text('Toque no mapa para marcar a origem.'),
          if (widget.config.demonstracao)
            OutlinedButton.icon(
              onPressed: () => _c.definirOrigem(MapaController.centroInicial, nome: 'Origem fictícia'),
              icon: const Icon(Icons.place_outlined),
              label: const Text('Usar origem fictícia'),
            )
          else if (_habilitado)
            OutlinedButton.icon(
              onPressed: _c.localizando ? null : _localizar,
              icon: const Icon(Icons.my_location),
              label: Text(_c.localizando ? 'Localizando...' : 'Usar localização atual'),
            ),
          if (_c.erroLocalizacao != null) AvisoMapa(_c.erroLocalizacao!),
          const SizedBox(height: 12),
          SegmentedButton<AlvoBusca>(
            segments: const [
              ButtonSegment(value: AlvoBusca.origem, label: Text('Origem')),
              ButtonSegment(value: AlvoBusca.destino, label: Text('Destino')),
            ],
            selected: {_c.alvo},
            onSelectionChanged: (v) {
              _texto.clear();
              _c.definirAlvo(v.first);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texto,
            enabled: _habilitado,
            maxLength: 150,
            decoration: InputDecoration(
              labelText: _c.alvo == AlvoBusca.origem ? 'Buscar origem' : 'Buscar destino',
              hintText: 'Academia ou endereço',
            ),
            onChanged: (_) => _c.limparBusca(),
            onSubmitted: (_) { if (_habilitado && !_c.buscando) _c.buscar(_texto.text); },
          ),
          FilledButton.icon(
            onPressed: !_habilitado || _c.buscando ? null : () => _c.buscar(_texto.text),
            icon: const Icon(Icons.search),
            label: Text(_c.buscando ? 'Buscando...' : 'Buscar'),
          ),
          if (_c.buscando) const LinearProgressIndicator(semanticsLabel: 'Buscando locais'),
          if (_c.erroBusca != null) AvisoMapa(_c.erroBusca!),
          if (_c.resultado != null && _c.resultado!.locais.isEmpty)
            const Text('Nenhum local encontrado.'),
          for (final local in _c.resultado?.locais ?? [])
            ListTile(
              leading: const Icon(Icons.place_outlined),
              title: Text(local.nome),
              subtitle: Text(local.endereco),
              onTap: () {
                _c.selecionarLocal(local);
                _texto.clear();
                _centralizar(local.posicao);
              },
            ),
          const Divider(height: 32),
          PontoMapa(rotulo: 'Origem', descricao: _c.nomeOrigem ??
              (_c.origem == null ? 'Não definida' : formatarCoordenada(_c.origem!)),
              limpar: _c.origem == null ? null : _c.limparOrigem),
          PontoMapa(rotulo: 'Destino', descricao: _c.destino?.nome ?? 'Não definido',
              limpar: _c.destino == null ? null : _c.limparDestino),
          const SizedBox(height: 12),
          SegmentedButton<ModoTransporte>(
            segments: const [
              ButtonSegment(value: ModoTransporte.carro, icon: Icon(Icons.directions_car), label: Text('Carro')),
              ButtonSegment(value: ModoTransporte.aPe, icon: Icon(Icons.directions_walk), label: Text('A pé')),
            ],
            selected: {_c.modo},
            onSelectionChanged: (v) => _c.definirModo(v.first),
          ),
          const SizedBox(height: 12),
          if (_c.modo == ModoTransporte.aPe)
            const Text('Rotas a pé podem não incluir informações completas de calçadas.'),
          FilledButton.icon(
            onPressed: _habilitado && _c.podeCalcular ? _calcular : null,
            icon: const Icon(Icons.route),
            label: Text(_c.calculando ? 'Calculando...' : 'Calcular rota'),
          ),
          if (_c.calculando) const LinearProgressIndicator(semanticsLabel: 'Calculando rota'),
          if (_c.erroRota != null) AvisoMapa(_c.erroRota!),
          if (_c.rota != null) ResumoRota(rota: _c.rota!),
        ],
      ),
    ),
  );

  @override
  void dispose() {
    _texto.dispose();
    _c.dispose();
    _sessao.dispose();
    // GoogleMap é proprietário do controller e realiza seu descarte.
    _mapa = null;
    super.dispose();
  }
}
