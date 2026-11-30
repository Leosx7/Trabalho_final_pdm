class Exercicio {
  final String id, nome;
  final int series, repeticoes;
  final double carga;
  const Exercicio({required this.id, required this.nome, required this.series,
    required this.repeticoes, required this.carga});

  factory Exercicio.fromMap(Map<String, dynamic> dados) => Exercicio(
    id: dados['id'] as String, nome: dados['nome'] as String,
    series: (dados['series'] as num).toInt(),
    repeticoes: (dados['repeticoes'] as num).toInt(),
    carga: (dados['carga'] as num).toDouble(),
  );
  Map<String, dynamic> toMap() => {
    'id': id, 'nome': nome, 'series': series, 'repeticoes': repeticoes, 'carga': carga,
  };
}
