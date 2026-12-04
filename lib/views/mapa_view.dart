import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../controllers/mapa_controller.dart';
import '../models/local_academia.dart';
import '../models/rota.dart';
import '../services/mapa_service.dart';
import '../services/mapa_service_mock.dart';
import '../utils/maps_loader.dart';
import '../utils/tema.dart';
import 'components/componentes.dart';
import 'components/componentes_mapa.dart';

class MapaView extends StatefulWidget {
  final bool demonstracao, mapsConfigurado, usarEmuladores;

  const MapaView({
    super.key,
    this.demonstracao = const bool.fromEnvironment('MAPS_DEMO'),
    this.mapsConfigurado = const bool.fromEnvironment('MAPS_CONFIGURED'),
    this.usarEmuladores = const bool.fromEnvironment('USE_FIREBASE_EMULATORS'),
  });

  @override
  State<MapaView> createState() => _MapaViewState();
}

class _MapaViewState extends State<MapaView> {
  final _consulta = TextEditingController();
  MapaController? _controller;
  GoogleMapController? _mapa;
  Future<bool>? _carregamentoMaps;
  bool _origemSimulada = false, _destinoSimulado = false;

  bool get _plataformaMaps => kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
  bool get _solicitarMapa => !widget.demonstracao &&
      widget.mapsConfigurado && _plataformaMaps;

  @override
  void initState() {
    super.initState();
    if (widget.demonstracao || widget.usarEmuladores || _solicitarMapa) {
      _controller = MapaController(
        service: widget.demonstracao ? const MapaServiceMock() : MapaService(),
      );
    }
    if (_solicitarMapa) _carregamentoMaps = carregarMaps();
  }

  @override
  void dispose() {
    _mapa = null;
    _consulta.dispose();
    _controller?.dispose();
    super.dispose();
  }

  String _coordenadas(LatLng p) =>
      '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';

  Future<void> _camera(CameraUpdate update) async {
    final mapa = _mapa;
    if (!mounted || mapa == null) return;
    try {
      await mapa.animateCamera(update);
    } catch (_) {
      // O mapa pode ter sido desmontado durante a operação.
    }
  }

  Future<void> _enquadrar(Iterable<LatLng> pontos) async {
    final lista = pontos.toList();
    if (lista.isEmpty) return;
    if (lista.every((p) => p == lista.first)) {
      await _camera(CameraUpdate.newLatLngZoom(lista.first, 15));
      return;
    }
    final sul = lista.map((p) => p.latitude).reduce(math.min);
    final norte = lista.map((p) => p.latitude).reduce(math.max);
    final oeste = lista.map((p) => p.longitude).reduce(math.min);
    final leste = lista.map((p) => p.longitude).reduce(math.max);
    if (leste - oeste > 180) {
      // Evita enquadramento inválido em trajetos que cruzam o antimeridiano.
      await _camera(CameraUpdate.newLatLngZoom(LatLng((sul + norte) / 2, 179), 2));
    } else {
      await _camera(CameraUpdate.newLatLngBounds(
        LatLngBounds(southwest: LatLng(sul, oeste), northeast: LatLng(norte, leste)),
        36,
      ));
    }
  }

  Future<void> _buscar(MapaController c) async {
    FocusScope.of(context).unfocus();
    await c.buscar(_consulta.text);
    if (!mounted || c.resultado == null || c.resultado!.simulado) return;
    await _enquadrar(c.locais.map((p) => p.posicao));
  }

  void _selecionar(MapaController c, LocalAcademia local, bool simulado) {
    setState(() {
      if (c.alvo == AlvoBusca.origem) {
        _origemSimulada = simulado;
      } else {
        _destinoSimulado = simulado;
      }
    });
    c.selecionarLocal(local);
    if (!simulado) {
      c.atualizarCentro(local.posicao);
      _camera(CameraUpdate.newLatLngZoom(local.posicao, 15));
    }
  }

  void _marcarOrigem(MapaController c, LatLng ponto, {bool simulado = false}) {
    setState(() => _origemSimulada = simulado);
    c.definirOrigem(ponto);
  }

  Future<void> _calcular(MapaController c) async {
    // Pontos fictícios nunca devem virar consultas externas, mesmo se o
    // modo do emulador mudar entre a busca e o cálculo da rota.
    await c.calcularRota(
      servicoSimulado: _origemSimulada || _destinoSimulado
          ? const MapaServiceMock() : null,
    );
    if (!mounted) return;
    final rota = c.rota;
    if (rota != null && !rota.simulado && !_origemSimulada && !_destinoSimulado) {
      await _enquadrar(rota.pontos);
    }
  }

  Widget _mapaReal(MapaController c) {
    final origem = c.origem;
    final destino = c.destino;
    final rota = c.rota;
    final locais = c.resultado;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 280,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(target: c.centro, zoom: 13),
          onMapCreated: (mapa) {
            if (mounted) _mapa = mapa;
          },
          onCameraMove: (posicao) => c.atualizarCentro(posicao.target),
          onTap: (ponto) => _marcarOrigem(c, ponto),
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          markers: {
            if (origem != null && !_origemSimulada)
              Marker(
                markerId: const MarkerId('origem'),
                position: origem,
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
                infoWindow: const InfoWindow(title: 'Origem'),
              ),
            if (destino != null && !_destinoSimulado)
              Marker(
                markerId: const MarkerId('destino'),
                position: destino.posicao,
                infoWindow: InfoWindow(title: destino.nome),
              ),
            if (locais != null && !locais.simulado)
              for (final local in locais.locais)
                Marker(
                  markerId: MarkerId('busca-${local.id}'),
                  position: local.posicao,
                  infoWindow: InfoWindow(title: local.nome),
                  onTap: () => _selecionar(c, local, false),
                ),
          },
          polylines: {
            if (rota != null && !rota.simulado && !_origemSimulada && !_destinoSimulado)
              Polyline(
                polylineId: const PolylineId('rota'),
                points: rota.pontos,
                color: verdePrincipal,
                width: 5,
              ),
          },
        ),
      ),
    );
  }

  Widget _interface(MapaController c, {required bool mapaReal}) => ListenableBuilder(
    listenable: c,
    builder: (context, _) {
      final resultado = c.resultado;
      final rota = c.rota;
      final origem = c.origem;
      final destino = c.destino;
      final simulado = widget.demonstracao || _origemSimulada || _destinoSimulado ||
          resultado?.simulado == true || rota?.simulado == true;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.demonstracao)
            const AvisoMapa(mensagem: 'Modo demonstração: consultas e rotas fictícias, sem rede no módulo de mapas.')
          else if (widget.usarEmuladores)
            const AvisoMapa(mensagem: 'Firebase Emulator: consultas simuladas por padrão. O mapa real, se habilitado, pode gerar custos.'),
          if (!mapaReal && !widget.demonstracao)
            const AvisoMapa(mensagem: 'Mapa geográfico não carregado. Use a pesquisa e o esquema local.'),
          if (simulado && !widget.demonstracao)
            const AvisoMapa(mensagem: 'Há dados fictícios nesta seleção. Não utilize para navegação.'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Destino'),
                selected: c.alvo == AlvoBusca.destino,
                onSelected: (_) {
                  _consulta.clear();
                  c.definirAlvo(AlvoBusca.destino);
                  c.limparBusca();
                },
              ),
              ChoiceChip(
                label: const Text('Origem'),
                selected: c.alvo == AlvoBusca.origem,
                onSelected: (_) {
                  _consulta.clear();
                  c.definirAlvo(AlvoBusca.origem);
                  c.limparBusca();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _consulta,
            maxLength: 150,
            textInputAction: TextInputAction.search,
            onChanged: (_) => c.limparBusca(),
            onSubmitted: (_) {
              if (!c.buscando) _buscar(c);
            },
            decoration: InputDecoration(
              labelText: c.alvo == AlvoBusca.destino ? 'Buscar destino' : 'Buscar origem',
              hintText: 'Academia ou endereço',
            ),
          ),
          OutlinedButton.icon(
            onPressed: c.buscando ? null : () => _buscar(c),
            icon: const Icon(Icons.search),
            label: const Text('Pesquisar'),
          ),
          if (c.buscando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(semanticsLabel: 'Pesquisando locais'),
            ),
          if (c.erroBusca != null)
            AvisoMapa(mensagem: c.erroBusca!, icone: Icons.error_outline),
          if (resultado != null) ...[
            Text(resultado.simulado ? 'Resultados fictícios' : 'Resultados',
                style: Theme.of(context).textTheme.titleMedium),
            if (resultado.locais.isEmpty) const Text('Nenhum local encontrado.'),
            for (final local in resultado.locais)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(local.nome),
                  subtitle: Text(local.endereco),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _selecionar(c, local, resultado.simulado),
                ),
              ),
          ],
          const SizedBox(height: 16),
          if (mapaReal) ...[
            const Text('Toque no mapa para marcar a origem, ou pesquise um endereço.'),
            const SizedBox(height: 8),
            _mapaReal(c),
          ] else ...[
            const Text('Defina a origem pela pesquisa de endereço.'),
          ],
          if (!mapaReal || simulado) ...[
            const SizedBox(height: 8),
            EsquemaMapa(origem: origem, destino: destino?.posicao,
                pontos: rota?.pontos ?? const []),
          ],
          if (widget.demonstracao)
            TextButton.icon(
              onPressed: () => _marcarOrigem(c, MapaController.centroInicial, simulado: true),
              icon: const Icon(Icons.flag_outlined),
              label: const Text('Usar origem fictícia'),
            ),
          PontoMapa(
            rotulo: 'Origem',
            descricao: origem == null ? 'Não definida'
                : '${c.nomeOrigem ?? _coordenadas(origem)}${_origemSimulada ? " (simulada)" : ""}',
            icone: Icons.trip_origin,
            limpar: origem == null ? null : () {
              setState(() => _origemSimulada = false);
              c.limparOrigem();
            },
          ),
          PontoMapa(
            rotulo: 'Destino',
            descricao: destino == null ? 'Não definido'
                : '${destino.nome}${_destinoSimulado ? " (simulado)" : ""}',
            icone: Icons.place_outlined,
            limpar: destino == null ? null : () {
              setState(() => _destinoSimulado = false);
              c.limparDestino();
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                avatar: const Icon(Icons.directions_car),
                label: const Text('Carro'),
                selected: c.modo == ModoTransporte.carro,
                onSelected: (_) => c.definirModo(ModoTransporte.carro),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.directions_walk),
                label: const Text('A pé'),
                selected: c.modo == ModoTransporte.aPe,
                onSelected: (_) => c.definirModo(ModoTransporte.aPe),
              ),
            ],
          ),
          if (c.modo == ModoTransporte.aPe)
            const AvisoMapa(mensagem: 'Rotas a pé podem não incluir calçadas ou travessias seguras. Confira o caminho.'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: c.podeCalcular ? () => _calcular(c) : null,
            icon: const Icon(Icons.route),
            label: const Text('Traçar rota'),
          ),
          if (!c.podeCalcular && !c.calculando)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Selecione uma origem e um destino diferentes.'),
            ),
          if (c.calculando)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: LinearProgressIndicator(semanticsLabel: 'Calculando rota'),
            ),
          if (c.erroRota != null)
            AvisoMapa(mensagem: c.erroRota!, icone: Icons.error_outline),
          if (rota != null)
            ResumoRota(rota: rota, pontosSimulados: _origemSimulada || _destinoSimulado),
          const SizedBox(height: 8),
          const Text('Distâncias e tempos são estimativas. O app não fornece navegação em tempo real.'),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return ConteudoPagina(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Academias', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Encontre locais para treinar e trace sua rota.'),
          const SizedBox(height: 16),
          if (c == null)
            AvisoMapa(mensagem: _plataformaMaps
                ? 'Google Maps não configurado. Consulte docs/ETAPA_3.md ou execute com MAPS_DEMO=true.'
                : 'Mapa nativo indisponível nesta plataforma. Use MAPS_DEMO=true para a demonstração.')
          else if (_carregamentoMaps == null)
            _interface(c, mapaReal: false)
          else
            FutureBuilder<bool>(
              future: _carregamentoMaps,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Column(children: [
                    LinearProgressIndicator(semanticsLabel: 'Carregando Google Maps'),
                    SizedBox(height: 8),
                    Text('Carregando Google Maps...'),
                  ]);
                }
                if (snapshot.data == true) return _interface(c, mapaReal: true);
                if (widget.usarEmuladores) return _interface(c, mapaReal: false);
                return const AvisoMapa(
                  mensagem: 'Não foi possível carregar o Google Maps. Confira a chave Web e a conexão; nenhuma consulta foi iniciada.',
                  icone: Icons.error_outline,
                );
              },
            ),
        ],
      ),
    );
  }
}
