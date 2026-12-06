import 'package:flutter/material.dart';
import '../../models/coordenada_mapa.dart';
import '../../models/rota.dart';

String formatarCoordenada(CoordenadaMapa p) =>
    '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';

class AvisoMapa extends StatelessWidget {
  final String mensagem;
  const AvisoMapa(this.mensagem, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(liveRegion: true, child: Text(mensagem)),
  );
}

class PontoMapa extends StatelessWidget {
  final String rotulo, descricao;
  final VoidCallback? limpar;
  const PontoMapa({super.key, required this.rotulo, required this.descricao, this.limpar});
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(rotulo),
    subtitle: Text(descricao),
    trailing: limpar == null ? null : IconButton(
      tooltip: 'Limpar $rotulo',
      onPressed: limpar,
      icon: const Icon(Icons.close),
    ),
  );
}

class ResumoRota extends StatelessWidget {
  final Rota rota;
  const ResumoRota({super.key, required this.rota});
  @override
  Widget build(BuildContext context) {
    final km = (rota.distanciaMetros / 1000).toStringAsFixed(2).replaceAll('.', ',');
    final minutos = (rota.duracaoSegundos / 60).ceil();
    return Semantics(liveRegion: true, child: Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(rota.simulado ? 'Rota simulada' : 'Resumo da rota'),
          Text('Distância: $km km'),
          Text('Duração estimada: $minutos min'),
        ]),
      ),
    ));
  }
}

/// Representação esquemática, não cartográfica, quando não há mapa real.
class EsquemaMapa extends StatelessWidget {
  final CoordenadaMapa? origem, destino;
  final Rota? rota;
  const EsquemaMapa({super.key, this.origem, this.destino, this.rota});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        const Text('Esquema de trajeto (sem mapa real)'),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          Icon(Icons.trip_origin, color: origem == null ? Colors.grey : Colors.green),
          Expanded(child: Divider(thickness: rota == null ? 1 : 4)),
          Icon(Icons.place, color: destino == null ? Colors.grey : Colors.red),
        ]),
        const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Origem'), Text('Destino'),
        ]),
      ]),
    ),
  );
}
