import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../models/rota.dart';
import '../../utils/tema.dart';

class AvisoMapa extends StatelessWidget {
  final String mensagem;
  final IconData icone;

  const AvisoMapa({
    super.key,
    required this.mensagem,
    this.icone = Icons.info_outline,
  });

  @override
  Widget build(BuildContext context) => Card(
    color: fundoCard,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: verdeEscuro),
          const SizedBox(width: 10),
          Expanded(child: Text(mensagem)),
        ],
      ),
    ),
  );
}

class PontoMapa extends StatelessWidget {
  final String rotulo, descricao;
  final IconData icone;
  final VoidCallback? limpar;

  const PontoMapa({
    super.key,
    required this.rotulo,
    required this.descricao,
    required this.icone,
    this.limpar,
  });

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icone, color: verdePrincipal),
    title: Text(rotulo),
    subtitle: Text(descricao),
    trailing: limpar == null
        ? null
        : IconButton(
            tooltip: 'Limpar $rotulo',
            onPressed: limpar,
            icon: const Icon(Icons.close),
          ),
  );
}

class ResumoRota extends StatelessWidget {
  final Rota rota;
  final bool pontosSimulados;

  const ResumoRota({super.key, required this.rota, this.pontosSimulados = false});

  static String distancia(int metros) => metros < 1000
      ? '$metros m'
      : '${(metros / 1000).toStringAsFixed(1).replaceAll(".", ",")} km';

  static String duracao(int segundos) {
    if (segundos < 60) return '$segundos s';
    final minutos = (segundos / 60).ceil();
    final horas = minutos ~/ 60;
    final resto = minutos % 60;
    return horas == 0 ? '$minutos min' : '$horas h $resto min';
  }

  @override
  Widget build(BuildContext context) => Card(
    color: verdeSuave,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rota.simulado || pontosSimulados
              ? 'Resultado com dados simulados'
              : 'Rota estimada',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text('Distância: ${distancia(rota.distanciaMetros)}'),
          Text('Duração: ${duracao(rota.duracaoSegundos)}'),
        ],
      ),
    ),
  );
}

/// Representação local, sem ruas, tiles, SDK ou serviço externo.
/// Não é uma carta geográfica nem uma indicação de navegação.
class EsquemaMapa extends StatelessWidget {
  final LatLng? origem, destino;
  final List<LatLng> pontos;

  const EsquemaMapa({
    super.key,
    this.origem,
    this.destino,
    this.pontos = const [],
  });

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        image: true,
        label: 'Esquema sem mapa geográfico. '
            '${origem == null ? "Origem não definida." : "Origem definida."} '
            '${destino == null ? "Destino não definido." : "Destino definido."} '
            '${pontos.isEmpty ? "Sem rota." : "Rota representada."}',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 170,
            child: CustomPaint(
              painter: _EsquemaPainter(origem, destino, pontos),
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      const Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          _Legenda(Colors.blue, 'Origem'),
          _Legenda(verdeEscuro, 'Destino'),
          _Legenda(verdePrincipal, 'Rota'),
        ],
      ),
      const SizedBox(height: 4),
      const Text('Esquema sem escala e sem ruas; não use para navegação.'),
    ],
  );
}

class _Legenda extends StatelessWidget {
  final Color cor;
  final String texto;
  const _Legenda(this.cor, this.texto);

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, color: cor, size: 14),
      const SizedBox(width: 6),
      Text(texto),
    ],
  );
}

class _EsquemaPainter extends CustomPainter {
  final LatLng? origem, destino;
  final List<LatLng> pontos;

  _EsquemaPainter(this.origem, this.destino, this.pontos);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fundoCard);
    final todos = [
      ...pontos,
      if (origem != null) origem!,
      if (destino != null) destino!,
    ];
    if (todos.isEmpty || size.width < 48 || size.height < 48) return;

    final minLat = todos.map((p) => p.latitude).reduce(math.min);
    final maxLat = todos.map((p) => p.latitude).reduce(math.max);
    final minLng = todos.map((p) => p.longitude).reduce(math.min);
    final maxLng = todos.map((p) => p.longitude).reduce(math.max);
    Offset projetar(LatLng p) => Offset(
      maxLng == minLng ? size.width / 2
          : 24 + (p.longitude - minLng) / (maxLng - minLng) * (size.width - 48),
      maxLat == minLat ? size.height / 2
          : 24 + (maxLat - p.latitude) / (maxLat - minLat) * (size.height - 48),
    );

    if (pontos.length >= 2) {
      final primeiro = projetar(pontos.first);
      final path = Path()..moveTo(primeiro.dx, primeiro.dy);
      for (final ponto in pontos.skip(1)) {
        final p = projetar(ponto);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, Paint()
        ..color = verdePrincipal
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke);
    }

    void marcador(LatLng? ponto, Color cor) {
      if (ponto == null) return;
      final p = projetar(ponto);
      canvas.drawCircle(p, 10, Paint()..color = Colors.white);
      canvas.drawCircle(p, 7, Paint()..color = cor);
    }
    marcador(origem, Colors.blue);
    marcador(destino, verdeEscuro);
  }

  @override
  bool shouldRepaint(covariant _EsquemaPainter oldDelegate) =>
      origem != oldDelegate.origem || destino != oldDelegate.destino ||
      pontos != oldDelegate.pontos;
}
