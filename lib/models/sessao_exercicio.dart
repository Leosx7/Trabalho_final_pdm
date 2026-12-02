import 'exercicio.dart';

class SerieRealizada {
  final int numero, repeticoes;
  final double carga;
  const SerieRealizada(this.numero, this.repeticoes, this.carga);
  factory SerieRealizada.fromMap(Map<String, dynamic> d) => SerieRealizada(
    (d['numero'] as num).toInt(), (d['repeticoes'] as num).toInt(), (d['carga'] as num).toDouble());
  Map<String, dynamic> toMap() => {'numero': numero, 'repeticoes': repeticoes, 'carga': carga};
}

class SessaoExercicio {
  final String id, fichaId, exercicioId, nome, anotacao;
  final int dataMs, seriesMeta, repsMeta;
  final double cargaMeta;
  final bool tecnicaOk;
  final List<SerieRealizada> series;
  const SessaoExercicio({required this.id, required this.fichaId, required this.exercicioId,
    required this.nome, required this.dataMs, required this.seriesMeta, required this.repsMeta,
    required this.cargaMeta, required this.series, this.anotacao = '', this.tecnicaOk = false});

  DateTime get data => DateTime.fromMillisecondsSinceEpoch(dataMs);
  bool get completa => series.length == seriesMeta;
  double get menorCarga => series.isEmpty ? 0 : series.map((s) => s.carga).reduce((a,b) => a < b ? a : b);
  double get maiorCarga => series.isEmpty ? 0 : series.map((s) => s.carga).reduce((a,b) => a > b ? a : b);
  bool get atingiuMeta => completa && tecnicaOk &&
    series.every((s) => s.repeticoes >= repsMeta && s.carga >= cargaMeta);
  double? sugerir(Exercicio plano) {
    if (!atingiuMeta || plano.incremento <= 0 || plano.carga != cargaMeta ||
      plano.series != seriesMeta || plano.repeticoes != repsMeta) return null;
    final meta = double.parse((cargaMeta + plano.incremento).toStringAsFixed(2));
    return meta <= 2000 ? meta : null;
  }
  factory SessaoExercicio.fromMap(String id, Map<String,dynamic> d) => SessaoExercicio(
    id: id, fichaId: d['fichaId'] as String, exercicioId: d['exercicioId'] as String,
    nome: d['nome'] as String, dataMs: (d['dataMs'] as num).toInt(),
    seriesMeta: (d['seriesMeta'] as num).toInt(), repsMeta: (d['repsMeta'] as num).toInt(),
    cargaMeta: (d['cargaMeta'] as num).toDouble(), tecnicaOk: d['tecnicaOk'] == true,
    anotacao: d['anotacao'] as String? ?? '',
    series: (d['series'] as List).map((s) => SerieRealizada.fromMap(Map<String,dynamic>.from(s as Map))).toList(),
  );
  Map<String,dynamic> toMap() => {
    'fichaId': fichaId, 'exercicioId': exercicioId, 'nome': nome, 'dataMs': dataMs,
    'seriesMeta': seriesMeta, 'repsMeta': repsMeta, 'cargaMeta': cargaMeta,
    'tecnicaOk': tecnicaOk, 'anotacao': anotacao, 'series': series.map((s) => s.toMap()).toList(),
  };
}
