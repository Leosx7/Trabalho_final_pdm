import 'exercicio.dart';

class Ficha {
  final String id, titulo, grupo, objetivo;
  final int diaSemana, minutos;
  final List<Exercicio> exercicios;
  const Ficha({required this.id, required this.titulo, required this.grupo,
    required this.diaSemana, this.exercicios = const [], this.objetivo = '', this.minutos = 0});

  factory Ficha.fromMap(String id, Map<String, dynamic> dados) => Ficha(
    id: id, titulo: dados['titulo'] as String, grupo: dados['grupo'] as String,
    diaSemana: (dados['diaSemana'] as num).toInt(),
    objetivo: dados['objetivo'] as String? ?? '',
    minutos: (dados['minutos'] as num?)?.toInt() ?? 0,
    exercicios: (dados['exercicios'] as List<dynamic>).map((e) =>
      Exercicio.fromMap(Map<String, dynamic>.from(e as Map))).toList(growable: false),
  );
  Map<String, dynamic> toMap() => {
    'titulo': titulo, 'grupo': grupo, 'diaSemana': diaSemana,
    'objetivo': objetivo, 'minutos': minutos,
    'exercicios': exercicios.map((e) => e.toMap()).toList(),
  };
}
