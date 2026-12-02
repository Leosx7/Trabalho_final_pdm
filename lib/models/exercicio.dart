class Exercicio {
  final String id, nome, observacoes;
  final int series, repeticoes, descanso;
  final double carga, incremento;
  final double? ultimaCarga;
  final int? ultimaSessaoMs;
  final bool ultimoCompleto;
  const Exercicio({required this.id, required this.nome, required this.series,
    required this.repeticoes, required this.carga, this.descanso = 60,
    this.observacoes = '', this.incremento = 0, this.ultimaCarga,
    this.ultimaSessaoMs, this.ultimoCompleto = false});

  factory Exercicio.fromMap(Map<String, dynamic> dados) => Exercicio(
    id: dados['id'] as String, nome: dados['nome'] as String,
    series: (dados['series'] as num).toInt(),
    repeticoes: (dados['repeticoes'] as num).toInt(),
    carga: (dados['carga'] as num).toDouble(),
    descanso: (dados['descanso'] as num?)?.toInt() ?? 60,
    observacoes: dados['observacoes'] as String? ?? '',
    incremento: (dados['incremento'] as num?)?.toDouble() ?? 0,
    ultimaCarga: (dados['ultimaCarga'] as num?)?.toDouble(),
    ultimaSessaoMs: (dados['ultimaSessaoMs'] as num?)?.toInt(),
    ultimoCompleto: dados['ultimoCompleto'] == true,
  );
  Map<String, dynamic> toMap() => {
    'id': id, 'nome': nome, 'series': series, 'repeticoes': repeticoes, 'carga': carga,
    'descanso': descanso, 'observacoes': observacoes, 'incremento': incremento,
    'ultimaCarga': ultimaCarga, 'ultimaSessaoMs': ultimaSessaoMs, 'ultimoCompleto': ultimoCompleto,
  };
  Exercicio comRegistro(Exercicio anterior) => Exercicio(
    id: id, nome: nome, series: series, repeticoes: repeticoes, carga: carga,
    descanso: descanso, observacoes: observacoes, incremento: incremento,
    ultimaCarga: anterior.ultimaCarga, ultimaSessaoMs: anterior.ultimaSessaoMs,
    ultimoCompleto: anterior.ultimoCompleto,
  );
}
